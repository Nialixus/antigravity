---
trigger: glob
globs: **/*.py, **/pyproject.toml
description: Python FastAPI + SQLModel + Pydantic v2 standards
---

# Python: FastAPI + SQLModel + Pydantic v2

## Structure
```
app/
├── __init__.py   # __version__, env, get_db, base schemas, EXCLUDED_ROUTES/PREFIXES, __all__
├── main.py       # app factory, lifespan, CORS, middleware, routers, exception handlers, openapi
├── cores/        # database.py, environment.py, security.py
├── models/       # SQLModel table=True (*_model.py), base_model.py
├── schemas/      # outbound (GenericSchema): generic, response, list, pagination, error, *_schema.py
├── requests/     # inbound Pydantic models (*_request.py)
├── routers/      # *_router.py
├── middlewares/  # jwt_middleware.py, api_key_middleware.py
├── exceptions/   # http, validation, rate_limit, general handlers
├── services/     # business logic, background workers (HTTP-agnostic)
├── utils/        # api_documentation.py (custom_openapi)
└── tests/        # test_*.py
```
- Every package `__init__.py` re-exports its public names with an explicit `__all__: list[str]`.
- Excluded routes: `/`, `/docs`, `/redoc`, `/openapi.json`, `/favicon.ico`, `/viewer`. Excluded prefixes: `/static`, `/assets`.
- Layering: routers → services → models. Routers never hold business logic. Services never import from routers or touch `Request`/HTTP status.

## Typing: syntax over dynamic values
If a contract can be expressed in syntax, it must be. Never defer structure to runtime dicts or duck typing.
1. Full type hints on every param, return, attribute, and constant. Use `T | None`, never `Optional`.
2. No raw `dict` across boundaries. Inbound = Pydantic `BaseModel`, outbound = `GenericSchema`, internal maps = `TypedDict`.
3. Finite value sets use `Literal[...]` or `StrEnum`, never bare `str`.
4. No `Any`. If a 3rd-party lib forces it, add an inline `# Reason: ...` comment.
5. Specialize generics: `ResponseSchema[ListSchema[EventSchema]]`, `list[str]`, `dict[str, int]`, `Generator[Session, None, None]`.
6. No `getattr`/`setattr`/`hasattr` or string-key access where a typed attribute works. Read middleware state through typed helpers.
7. Every endpoint declares both `response_model=ResponseSchema[...]` and `-> ResponseSchema[...]`. Never return dicts.
8. Chain exceptions: `raise X(...) from err` or `from None` (B904).

Example: `def get_user(user_id: str, db: Session = Depends(get_db)) -> ResponseSchema[UserSchema]` returning `ResponseSchema(data=UserSchema.model_validate(user))`.

## Lint (`pyproject.toml`)
```toml
[tool.ruff]
line-length = 120
[tool.ruff.lint]
select = ["E", "W", "F", "I", "UP", "B", "SIM", "RUF", "S", "ASYNC", "PTH", "C4"]
ignore = ["E501"]
[tool.ruff.lint.per-file-ignores]
"app/tests/**" = ["S101"]
[tool.mypy]
strict = true
disallow_untyped_defs = true
disallow_incomplete_defs = true
check_untyped_defs = true
no_implicit_optional = true
warn_return_any = true
```
Before finishing: `uv run ruff format .`, `uv run ruff check .`, `uv run mypy .`, `uv run pytest`. Zero warnings. `# noqa` only when impossible to resolve cleanly.

## Base abstractions (define once, never redefine)
- **`GenericSchema(BaseModel)`**: `@computed_field @property schema_id -> str` returns `self.__class__.__name__`. Every outbound schema inherits it.
- **`ResponseSchema[T](GenericSchema, Generic[T])`**: `version: str = __version__`, `message: str = "API is running successfully"`, `data: T | None = Field(...)`. All responses use it, including handled errors. Payload-less actions use `ResponseSchema[None]`.
- **`ListSchema[T]`**: `items: list[T]`, `pagination: PaginationSchema`, optional `user: UserSchema | None`.
- **`PaginationSchema`**: `total_items`, `page`, `limit`, `total_pages`, `has_more`, plus `create(total_items, page, limit)` that clamps `page`/`limit` ≥1 and uses `ceil`.
- **`PaginationRequest(BaseModel)`**: `page` (default 1, ge=1), `limit` (default 20, ge=1, le=100), `search`, `sort_by`, `sort_order: Literal["asc", "desc"] = "asc"`. Extend it for domain filters, never copy it.
- **`ErrorDetailSchema(GenericSchema)`**: `loc: list[str] | None`, `msg: str`, `type: str | None`.
- **`BaseDBModel(SQLModel)`**: `id: str` (UUID4 factory, `primary_key=True`, `index=True`, `max_length=255`) and `created_at` (UTC factory). Table models extend it. Don't re-declare `id` or `created_at`.

## Database
- Table models: `table=True`, explicit `__tablename__ = "stellar_..."`, `Field(...)` with types, max lengths, indexes, `description`. Foreign keys: `sa_column=Column(String(255), ForeignKey("t.id", ondelete="CASCADE"), nullable=...)`.
- Engine: `pool_pre_ping=True`, `pool_recycle=3600`, `echo=False`. `init_db()` imports **all** models before `SQLModel.metadata.create_all(engine)`.
- `get_db() -> Generator[Session, None, None]` yields `Session(engine)` inside a `with`.
- Schema changes go through **Alembic migrations**, never ad-hoc `create_all` in production. Never edit an applied migration.
- Avoid N+1: use `selectinload`/`joinedloader` or a single joined query. Always paginate list queries, with `limit` capped (`le=100`).
- Index columns used in `where`/`order_by`. Commit once per request/unit of work. Roll back on error.
- Use `datetime.now(UTC)`, never naive `utcnow()`. Store UTC.

## Config & security
- `env = Environment()` singleton (`BaseSettings`, `SettingsConfigDict(env_file=os.getenv("ENV_FILE", ".env"), extra="ignore")`). A `@model_validator(mode="before")` strips quotes. **Never open `.env` files.** Read config only via `env.<ATTR>`.
- `security.py`: bcrypt `hashpw`/`checkpw`. JWTs carry a UTC expiry (access ≈15 min), a token version for revocation, and `decoder(token, expected_type="access"|"refresh")`.
- CORS: explicit origin allow-list. Never `*` with credentials.
- Never return password hashes, tokens, or internal IDs not meant for clients. Output schemas expose only what's needed.
- Use `secrets`/`hmac.compare_digest` for token/key comparison. Never `random` for security.
- Rate-limit auth and other expensive endpoints. Validate uploads (type, size) before processing.

## Routers
- Inject `db: Session = Depends(get_db)` and `params: PaginationRequest = Depends()`.
- Role guards read `request.state` set by the middleware.
- Docstrings document sort fields and filters for Swagger.
- Thin routers: query → map to schema → wrap in `ResponseSchema`. Logic lives in `services/`.
- DRY: when two routers repeat a schema mapping or pagination block, extract a helper or `Schema.from_model()`.
- Use correct status codes (`201` create, `204`/`ResponseSchema[None]` delete, `404`, `409`, `422`). Raise `HTTPException(...) from None`.

## Async & performance
- Use `async def` only when awaiting async I/O. Never call blocking code (sync DB, `requests`, `time.sleep`, heavy CPU) inside `async def`. Use `def` endpoints (threadpool) or `run_in_threadpool`.
- Use `httpx` for outbound HTTP, with explicit timeouts. Never make a call with no timeout.
- Long tasks: `BackgroundTasks` for short work, a real queue/worker for heavy or retried work.

## Middlewares
- `BaseHTTPMiddleware`. Skip `OPTIONS`, WebSocket upgrades, `EXCLUDED_ROUTES`, `EXCLUDED_PREFIXES`.
- Attach `request.state.user_id`, `user_role`, `token_version`.
- On failure, return `JSONResponse(401, ResponseSchema[None](message=..., data=None).model_dump())`.
- `HTTPBearerToken(HTTPBearer)` with `auto_error=False` so Swagger shows "Authorize" without conflicting with the middleware.

## Exceptions
Never leak stack traces. Register handlers in `main.py`, each returning a `ResponseSchema` envelope:
```python
app.add_exception_handler(RateLimitExceeded, rate_limit_exception)        # ResponseSchema[None]
app.add_exception_handler(HTTPException, http_exception)                  # ResponseSchema[None]
app.add_exception_handler(RequestValidationError, validation_exception)   # 422, ResponseSchema[list[ErrorDetailSchema]]
app.add_exception_handler(Exception, general_exception)                   # ResponseSchema[None], log with traceback
```
Domain errors: define small exception classes in the service layer, mapped to HTTP errors in one place. Don't raise `HTTPException` from services.

## Services & logging
- Plain classes independent of HTTP and `Request`. Config from `env` only.
- `logging.getLogger(__name__)`. No `print`. Use lazy formatting (`logger.info("x=%s", x)`). Never log secrets or PII.

## OpenAPI (`utils/api_documentation.py`)
`custom_openapi(app)` post-processes the schema: mangled generics → `ResponseSchema[ListSchema[X]]`, prefix `Request > `/`Response > `, strip prefixes from `schema_id` examples, remove `HTTPValidationError`/`ValidationError`, rename `Body_import_...`. Attach with `app.openapi = custom_openapi(app)`.

## Tests
- `unittest.TestCase`, `-> None` on every test method. (`pytest` as the runner is fine.)
- `MagicMock(spec=Session)` with `.exec.return_value.all/one`. `unittest.mock.patch` for services and security.
- Assert the envelope (`message`, `data`) and domain invariants. Cover auth failure, validation failure, not-found, and empty-list cases.
- No network or real DB in unit tests. Tests must be deterministic (freeze time, seed randomness).
