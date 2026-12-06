---
trigger: glob
globs: **/*.dart, **/pubspec.yaml, **/analysis_options.yaml
description: Flutter/Dart Modular MVC standards
---

# Flutter & Dart: Modular MVC

Deps: `dart_fusion_flutter` (git `https://github.com/Nialixus/dart_fusion.git`, path `dart_fusion_flutter`), `flutter_bloc ^8.1.6`, `dio ^5.7.0`.

## Structure
```
lib/src/
├── shared/    # shared.dart (`library shared;`) + models/ controllers/ views/
└── <feature>/ # <feature>.dart (`library <feature>;`) + models/ controllers/ views/
lib/main.dart
```
- **Models**: immutable, extend `DModel`.
- **Views**: UI only, no business logic or HTTP.
- **Controllers**: logic and state (`GeneralCubit`/`Cubit`; `TextEditingController`/`ValueNotifier`/`ScrollController` for UI).
- **Repository** (optional): typed `Dio` client in `GeneralRepository`.
- Features never import each other's internals. Share via `shared/` or the feature's library root.

## Widget rules
1. `StatelessWidget` by default.
2. `StatefulWidget` only for `initState`/`dispose` (controllers, scroll, tabs, animations).
3. Underscore prefix **only** on `State` classes (`_FeaturePageState`). Everywhere else use public names.
4. Module root: `library <feature>;` with `part 'models/...';`, `part 'controllers/...';`, `part 'views/...';`. Subfiles: `part of '../<feature>.dart';`. No cross-imports inside a module.
5. Theming (DRY): never write `final theme = Theme.of(context);`. Use `context.text.*` and `context.color.*`:
   ```dart
   extension BuildContextThemeExtension on BuildContext {
     ThemeData get theme => Theme.of(this);
     TextTheme get text => theme.textTheme;
     ColorScheme get color => theme.colorScheme;
   }
   ```
6. Extract sub-widgets as **classes**, not `_buildX()` helper methods. `build()` ≤80 lines.
7. `const` constructors and `const` widgets wherever possible. Use `ListView.builder`/`.separated` for long lists. Add `Key`s to dynamic list items.
8. Never use `BuildContext` after an `await` without checking `context.mounted`.
9. No `print`/`debugPrint` in committed code. Use a logger.
10. Strings via l10n, colors/text via the theme, spacing via shared constants.
11. Accessibility: `Semantics`/`tooltip` on icon-only buttons, tap targets ≥48dp, text must scale.
12. Store tokens in secure storage (`flutter_secure_storage`), never `SharedPreferences`.

## Base abstractions (define once in `shared/`, never redefine)
```dart
abstract class GeneralRepository {
  GeneralRepository({Dio? dio})
      : dio = dio ?? Dio(BaseOptions(
          baseUrl: 'https://api.example.com',
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 15),
          headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
        ));
  final Dio dio;
}

// GeneralGetStates<T> (reads) / GeneralSendStates<T> (POST/PUT/DELETE):
// extend DModel with `final String message; final T data;`, `toJSON` (...super.toJSON), `copyWith`.

abstract class GeneralCubit<T extends Object, U extends GeneralRepository> extends Cubit<T> {
  GeneralCubit({required T state, required this.repository})
      : initialState = state, super(state) { init(); }
  final T initialState;
  final U repository;
  Future<void> init() async {}
  Future<void> reset() async => emit(initialState);
  @override
  void emit(T state) { if (!isClosed) super.emit(state); }
}
```

## Model rules
1. Extends `DModel`. All fields `final`. `const` constructor, named params.
2. `static T fromJSON(JSON value)` (static method, **not** a factory) so tear-offs work: `.map(ItemModel.fromJSON)`.
   - Primitives: `value.of('key')`, no fallback (defaults `''`, `0`, `false`).
   - Objects: `value.of<JSON>('key', {})`. Lists: `value.of<List>('key', [])`. Fallbacks always required.
   - Lists: `.map(Sub.fromJSON).toList()` or `.to((i, e) => Sub.fromJSON(e))`.
3. `toJSON`: flat map with `...super.toJSON`. For lists of `DModel`, use `items.toJSON`.
4. `copyWith` with nullable params.
5. `factory X.test({bool random = true})` with realistic mocks via `General.number/name/avatar(random: random)`.

```dart
part of '../feature.dart';
class ItemModel extends DModel {
  const ItemModel({required this.id, required this.title});
  final int id;
  final String title;
  @override ItemModel copyWith({int? id, String? title}) =>
      ItemModel(id: id ?? this.id, title: title ?? this.title);
  @override JSON get toJSON => {...super.toJSON, 'id': id, 'title': title};
  static ItemModel fromJSON(JSON value) =>
      ItemModel(id: value.of('id'), title: value.of('title'));
  factory ItemModel.test({bool random = true}) =>
      ItemModel(id: General.number(random: random), title: General.name(random: random));
}
```

## Controller rules
- States: `sealed class FeatureStates<T> extends GeneralGetStates<T>` with `FeatureLoading`, `FeatureSuccess`, `FeatureError` (data = `StackTrace`).
- **`FeatureLoading` passes `X.test()` data** so `AutoShimmer`/Skeletonizer renders populated widgets with no null errors.
- Override `init()` to fetch. Wrap requests in `try`, catch `DioException` (message: `e.response?.data?['message'] ?? e.message`) and `catch (e, s)`, then emit `FeatureError`.
- Debounce real-time search (`GeneralDebouncer`/`Timer`). Never fire a request per keystroke.
- After a mutation succeeds, call a **silent refresh** (`refreshItems()`) that updates data without emitting `Loading`. Never re-shimmer the whole page.
- Cancel in-flight requests (`CancelToken`) and ignore stale responses on rapid re-fetch.
- UI controllers (`TextAreaController`, etc.) dispose their own `FocusNode`s.

## View rules
- **Page** (`StatefulWidget`): create controllers in `initState`. `dispose` calls `controller.close()` and `scrollController.dispose()`. Use `BlocProvider.value` + `BlocBuilder` with a `switch` over states. Loading and Success share one `AutoShimmer(enabled: state is FeatureLoading)` branch.
- **Error view**: always has a retry button wired to the controller (`onPressed: controller.fetchItems`).
- **Presentational widget** (`StatelessWidget`): data in via constructor, events out via callbacks.
- **Mutation dialog/form** (`BlocConsumer`):
  - Never replace the screen with an error/loading page. Keep inputs visible.
  - `listener`: success → `Utils.showToast` + `Navigator.pop(context, true)`; error → `Utils.showErrorToast`.
  - `builder`: pass `isLoading: state is FeatureSendLoading` to the action button and disable other actions while loading.
  - Caller awaits the result and, when `true`, runs a silent refresh.
  - Expose `Future<T?> push<T>(BuildContext c) => General.pushDialog<T>(c, child: this);`.
- Routes: one `GoRoute` per feature in `Routes` (`shared`), providing controllers at page boundaries.

## Lint & verify
- `analysis_options.yaml`: `flutter_lints`, `strict-casts`, `strict-inference`, `strict-raw-types`. No `dynamic`. Use `!` only where null is provably impossible.
- Before finishing: `dart format .`, `flutter analyze`, `flutter test`. Zero warnings.
- After changing models/annotations: `dart run build_runner build --delete-conflicting-outputs`. Never hand-edit `*.g.dart`/`*.freezed.dart`.
- Widget tests for pages with state branches (loading / success / error). Unit tests for controllers with a mocked repository.
