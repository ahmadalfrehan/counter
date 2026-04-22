# Senior Flutter Developer — Interview Q&A Guide

> 105 questions across 7 topics. Each answer is written at senior level depth.

---

## 📌 TABLE OF CONTENTS

1. [Flutter Internals](#1-flutter-internals)
2. [Dart Internals](#2-dart-internals)
3. [State Management](#3-state-management)
4. [Architecture](#4-architecture)
5. [Performance](#5-performance)
6. [Platform Channels & Native](#6-platform-channels--native)
7. [Testing](#7-testing)

---

## 1. Flutter Internals

---

**Q1. Explain the three trees in Flutter: Widget tree, Element tree, and RenderObject tree.**

**A:** Flutter uses three separate trees that work together:

- **Widget tree** — Immutable configuration objects. They are lightweight and rebuilt frequently. Widgets describe *what* the UI should look like.
- **Element tree** — Mutable objects that hold the actual lifecycle state. Each widget has a corresponding element. Elements reconcile old and new widget trees to determine what changed.
- **RenderObject tree** — Handles actual layout, painting, and hit-testing. RenderObjects are expensive and are reused as much as possible.

When `setState` is called, Flutter marks elements as dirty and rebuilds only the affected subtree. The element tree diffs old vs new widgets, and only updates render objects when necessary — this is what makes Flutter performant.

---

**Q2. What is the difference between `StatelessWidget` and `StatefulWidget` at the element level?**

**A:**
- `StatelessWidget` creates a `StatelessElement`, which simply calls `build()` on the widget when needed.
- `StatefulWidget` creates a `StatefulElement`, which also creates and holds a `State` object. The `State` persists across rebuilds — even when the widget itself is recreated. The element links the widget (configuration) to the state (mutable data).

This is why you can call `setState()` inside `State` and it only triggers a rebuild of that subtree without losing state.

---

**Q3. What are Keys in Flutter, and when should you use `GlobalKey`, `ValueKey`, and `UniqueKey`?**

**A:** Keys help Flutter identify which element corresponds to which widget during reconciliation.

- **`ValueKey`** — Use when items have a unique, stable identifier (e.g., `ValueKey(item.id)` in a list). Prevents Flutter from wrongly reusing state between different items.
- **`UniqueKey`** — Generates a new key every build, forcing widget replacement. Useful when you explicitly want to throw away state (e.g., refreshing a widget).
- **`GlobalKey`** — Provides a reference to a widget's `State` or `RenderObject` from anywhere in the tree. Use sparingly — it introduces tight coupling. Common use cases: `Form` validation, accessing `ScaffoldState`, or getting the size of a widget.

Without keys in dynamic lists, Flutter may incorrectly preserve state (e.g., a `Checkbox` state staying on an item that moved positions).

---

**Q4. What is `BuildContext` and what does it represent?**

**A:** `BuildContext` is a reference to the element in the element tree. It gives a widget its position in the tree and is used to:

- Traverse ancestors via `context.findAncestorWidgetOfExactType<T>()` or `context.dependOnInheritedWidgetOfExactType<T>()`.
- Access `InheritedWidget` data (e.g., `Theme.of(context)`, `MediaQuery.of(context)`).
- Navigate via `Navigator.of(context)`.

A common pitfall: using `BuildContext` after an `async` gap without checking `mounted`. After `await`, the widget may have been unmounted, making the context invalid.

---

**Q5. How does `InheritedWidget` work under the hood?**

**A:** `InheritedWidget` registers itself in the element tree. When a descendant calls `context.dependOnInheritedWidgetOfExactType<T>()`, Flutter records a dependency between that element and the nearest `InheritedWidget` of that type.

When the `InheritedWidget` changes (i.e., `updateShouldNotify` returns `true`), Flutter marks all dependent elements as dirty and rebuilds them. This is the foundation for `Theme`, `MediaQuery`, `Provider`, and most reactive state solutions.

The key method is `updateShouldNotify(oldWidget)` — it controls whether dependents rebuild when the `InheritedWidget` is replaced.

---

**Q6. What is the difference between `hot reload` and `hot restart`?**

**A:**
- **Hot reload** — Injects updated code into the Dart VM without restarting the app. It rebuilds the widget tree from the current state. State is preserved. Works for most UI changes. Does NOT apply changes to `initState`, `dispose`, constructors, or static fields.
- **Hot restart** — Fully restarts the Dart VM and the app. All state is lost. Required when you change app-level configuration, `main()`, or anything hot reload can't handle.

---

**Q7. What is `RepaintBoundary` and when should you use it?**

**A:** `RepaintBoundary` creates a separate compositing layer for its child. When the child repaints, only that layer is re-rasterized — the rest of the screen is untouched.

Use it when:
- A part of the UI repaints frequently (e.g., an animation) while the rest is static.
- You have an expensive widget that shouldn't trigger repaints in siblings.

Overusing it has costs: each boundary uses additional GPU memory for its layer. Use Flutter DevTools' "Highlight Repaints" to identify unnecessary repaints before adding boundaries.

---

**Q8. Explain the Flutter rendering pipeline.**

**A:** Flutter's rendering pipeline runs per frame:

1. **Animate** — Tickers advance animations.
2. **Build** — Dirty widgets are rebuilt (the `build()` method is called).
3. **Layout** — RenderObjects calculate their sizes and positions via the `performLayout()` method, using constraints passed down and sizes returned up.
4. **Paint** — RenderObjects paint themselves onto layers via `paint()`.
5. **Composite** — Layers are composited (by Skia/Impeller) into a final image.
6. **Rasterize** — The GPU rasterizes the composited scene for display.

Understanding this is key for debugging jank: build and layout phases run on the UI thread; compositing and rasterization happen on the raster thread.

---

**Q9. What are `Slivers` and when should you use them?**

**A:** Slivers are the low-level building blocks for scrollable areas. They are lazy, meaning they only build what's currently visible. `ListView`, `GridView`, and `CustomScrollView` all use slivers internally.

Use slivers directly when:
- You need a `CustomScrollView` with mixed content (e.g., a collapsing app bar + grid + list).
- You need fine-grained scroll physics or lazy loading.
- Common slivers: `SliverAppBar`, `SliverList`, `SliverGrid`, `SliverToBoxAdapter`, `SliverPersistentHeader`.

---

**Q10. What is the difference between `const` and `final` in widget construction, and why does it matter for performance?**

**A:**
- `final` — Runtime constant; assigned once.
- `const` — Compile-time constant; the object is canonicalized. Two `const` constructors with the same arguments return the same instance.

In Flutter, `const` widgets are never rebuilt. The framework sees they are identical objects and skips diffing them entirely. This is a significant optimization in widget trees with stable subtrees. Prefer `const` wherever possible — it is one of the cheapest performance wins.

---

**Q11. What is `LayoutBuilder` and how does it differ from `MediaQuery`?**

**A:**
- `MediaQuery.of(context)` — Returns the device's full screen metrics. It rebuilds dependents whenever screen size changes (e.g., rotation).
- `LayoutBuilder` — Provides the constraints of the *parent widget*, not the full screen. This is more accurate for building responsive layouts inside containers that may not fill the screen (e.g., inside a `Column` or `Card`).

Use `LayoutBuilder` when you need to adapt to the available space of a parent, not the full screen.

---

**Q12. What is the purpose of the `Ticker` and `TickerProvider`?**

**A:** A `Ticker` calls a callback every animation frame (every vsync tick). `AnimationController` requires a `TickerProvider` to source its ticks.

- `SingleTickerProviderStateMixin` — For a single `AnimationController`.
- `TickerProviderStateMixin` — For multiple controllers.

Tickers are automatically paused when the widget is off-screen, preventing unnecessary CPU usage. Forgetting to dispose an `AnimationController` leaks the ticker.

---

**Q13. How does Flutter handle gesture disambiguation?**

**A:** Flutter uses a **gesture arena**. When multiple gesture recognizers are active (e.g., a `GestureDetector` inside a `ListView`), all recognizers enter the arena for a pointer event. They can either:
- **Declare victory** — They are the winner and handle the gesture.
- **Declare defeat** — They drop out.

The arena resolves when only one recognizer remains or one declares victory. This is how Flutter handles conflicts like horizontal drag inside a vertical scroll — the scroll wins after a threshold is passed, and the child drag concedes.

---

**Q14. What is `Overlay` in Flutter and when would you use it?**

**A:** `Overlay` is a `Stack`-like widget managed by the `Navigator`. It allows inserting floating widgets (called `OverlayEntry`) on top of all other content, independent of the widget tree.

Use cases:
- Custom tooltips or popovers.
- Drag-and-drop feedback widgets.
- Loading indicators that span the full screen.
- Custom dropdown menus.

You obtain the overlay with `Overlay.of(context)` and insert entries with `overlay.insert(entry)`. Always remove entries when done to avoid leaks.

---

**Q15. What is Impeller and how does it differ from Skia?**

**A:** Impeller is Flutter's new rendering backend, designed to replace Skia. Key differences:

- **Shader compilation** — Skia compiles shaders at runtime, causing jank on first render. Impeller pre-compiles shaders at build time, eliminating this jank.
- **Architecture** — Impeller uses a smaller, purpose-built Metal (iOS) and Vulkan (Android) API surface instead of OpenGL/Skia's general-purpose approach.
- **Result** — More predictable, consistent frame times with no first-frame shader stutter.

As of Flutter 3.x, Impeller is the default on iOS and in preview on Android.

---

## 2. Dart Internals

---

**Q1. How does Dart's event loop work? Explain the microtask queue vs the event queue.**

**A:** Dart is single-threaded and uses an event loop with two queues:

- **Microtask queue** — High priority. Processed before each event. Populated by `scheduleMicrotask()` and `Future.microtask()`. Also, `.then()` callbacks on already-completed futures use microtasks.
- **Event queue** — Normal priority. Populated by I/O, timers (`Future.delayed`), user input, etc.

The loop: run all microtasks → process one event → run all microtasks → repeat. This means microtasks can starve the event queue if they keep scheduling more microtasks. Understanding this is critical for debugging subtle async ordering issues.

---

**Q2. What is the difference between `async/await` and `Future.then()`?**

**A:** Both are syntactic representations of the same underlying machinery, but `async/await` is far more readable and composable.

- `async/await` — Suspends execution at `await` and resumes when the Future completes. Error handling uses try/catch.
- `.then()` — Chains callbacks. Error handling uses `.catchError()`. Can lead to callback chains that are hard to read.

Under the hood, `async/await` is compiled to a state machine using `Future.then()`. They are semantically equivalent but `async/await` is the preferred modern style.

---

**Q3. What are Isolates and when should you use them?**

**A:** Isolates are Dart's concurrency model — each isolate has its own memory heap and event loop. They don't share memory; they communicate by passing messages (copies of data).

Use isolates for:
- CPU-intensive work: JSON parsing of large payloads, image processing, encryption.
- Anything that would block the UI thread for more than ~8ms (one frame at 120fps).

In Flutter, `compute()` is a convenience wrapper that spawns a short-lived isolate. For long-lived background work, use `Isolate.spawn()` with `SendPort`/`ReceivePort` for bi-directional communication. Dart 3 introduced `Isolate.run()` for simpler one-shot tasks.

---

**Q4. Explain Dart's null safety and the difference between `?`, `!`, `??`, and `??=`.**

**A:**
- `T?` — Nullable type. Can be null.
- `T` — Non-nullable type. Cannot be null (guaranteed at compile time).
- `!` — Null assertion operator. Tells the compiler "I know this is non-null." Throws a `Null check operator used on a null value` at runtime if wrong.
- `??` — Null coalescing: `a ?? b` returns `a` if non-null, else `b`.
- `??=` — Null-aware assignment: assigns only if the variable is currently null.

Sound null safety means the compiler proves non-nullability statically — no null pointer exceptions if you avoid `!` carelessly.

---

**Q5. What are Streams in Dart? What is the difference between a single-subscription and a broadcast stream?**

**A:** A `Stream` is a sequence of asynchronous events. It can emit data, errors, and a done event.

- **Single-subscription stream** — Can only have one listener. Typical for file reads, HTTP responses. Starts producing events when listened to and stops when cancelled.
- **Broadcast stream** — Can have multiple listeners. Events are fired regardless of listener count (listeners may miss events if they subscribe late). Created with `StreamController.broadcast()`.

Common Flutter usage: `StreamBuilder` consumes a stream and rebuilds the UI on each event. BLoC uses `StreamController` or `rxdart` streams heavily.

---

**Q6. What are Dart mixins and how do they differ from interfaces and abstract classes?**

**A:**
- **Abstract class** — Can have implementations; used for inheritance. A class can only extend one.
- **Interface** — In Dart, every class implicitly defines an interface. Use `implements` to adopt it without inheriting implementation. Must implement all members.
- **Mixin** — A way to reuse code across class hierarchies without inheritance. Use `with`. A mixin cannot be instantiated. Use `mixin on T` to restrict which classes can use it.

Example: `SingleTickerProviderStateMixin` is a mixin that adds ticker functionality to a `State` without requiring inheritance from a specific class.

---

**Q7. Explain Dart generics and their variance (covariance/contravariance).**

**A:** Dart generics are covariant by default — `List<Dog>` is a subtype of `List<Animal>`. This is convenient but can cause runtime errors if you add an `Animal` to a `List<Dog>` reference held as `List<Animal>`.

Dart does not support declaration-site variance annotations (`in`/`out` like Kotlin). Type safety in these cases relies on runtime checks. For function types, Dart uses contravariance for parameters and covariance for return types — consistent with standard type theory.

Generics enable type-safe data structures, repository patterns, and result types (e.g., `Either<Failure, T>`).

---

**Q8. What is `late` in Dart and what are its risks?**

**A:** `late` defers initialization of a non-nullable variable. It promises the compiler "this will be set before use."

- **`late final`** — Initialized once, lazily. Safe pattern for expensive initialization.
- **`late var`** — Can be reassigned. Less safe.

Risk: If you access a `late` variable before it's assigned, you get a `LateInitializationError` at runtime — not caught at compile time. Use `late` only when you can guarantee initialization order.

---

**Q9. How does Dart handle memory management and garbage collection?**

**A:** Dart uses a generational garbage collector:

- **Young generation** — New, short-lived objects. Collected frequently and cheaply using a semi-space copying collector.
- **Old generation** — Objects that survive multiple collections. Collected less frequently.

Flutter's GC is designed to minimize pauses. The most common issue in Flutter is memory leaks from:
- Unclosed `StreamSubscription`s.
- Uncancelled `Timer`s.
- `AnimationController`s not disposed.
- Closures retaining large objects.

Use Flutter DevTools' memory profiler to identify leaks.

---

**Q10. What are extension methods in Dart and what are their limitations?**

**A:** Extensions add new methods to existing types without subclassing.

```dart
extension StringExtension on String {
  bool get isValidEmail => RegExp(r'...').hasMatch(this);
}
```

Limitations:
- Cannot add instance variables or override existing methods.
- Extensions are resolved statically — no polymorphism.
- Ambiguity if two extensions define the same method; must use explicit extension invocation: `MyExtension(value).method()`.

---

**Q11. What are sealed classes in Dart 3 and how do they improve pattern matching?**

**A:** A `sealed` class can only be subclassed within the same library. The compiler knows all possible subtypes, enabling exhaustive pattern matching with `switch`.

```dart
sealed class Result {}
class Success extends Result { final String data; ... }
class Failure extends Result { final String error; ... }

switch (result) {
  case Success s => print(s.data);
  case Failure f => print(f.error);
  // No default needed — compiler knows all cases
}
```

This is ideal for modeling state (loading/success/error) with compile-time exhaustiveness checking — no forgotten cases.

---

**Q12. What is the difference between `==` operator and `identical()` in Dart?**

**A:**
- `==` — Equality check. Can be overridden. By default, checks reference identity.
- `identical(a, b)` — Checks if two references point to the exact same object in memory. Cannot be overridden.

For value objects (like model classes), override `==` and `hashCode` together. Using packages like `equatable` or `freezed` automates this. Forgetting to override `hashCode` when overriding `==` causes broken `Map`/`Set` behavior.

---

**Q13. How does Dart's `const` constructor work and what are canonicalized instances?**

**A:** A `const` constructor creates a compile-time constant object. All `const` instances with identical arguments are the same object (canonicalized) — stored once in memory.

```dart
const a = Color(0xFF000000);
const b = Color(0xFF000000);
identical(a, b); // true — same instance
```

For this to work: all fields must be `final`, and the constructor body must be empty (only initializer lists). This is why Flutter's built-in widgets extensively use `const` — it's both a memory and performance optimization.

---

**Q14. What are `typedef` and function types in Dart?**

**A:** `typedef` creates an alias for a function type, improving readability:

```dart
typedef VoidCallback = void Function();
typedef Predicate<T> = bool Function(T value);
```

Dart functions are first-class objects. Function types are important for callbacks, dependency injection, and functional patterns. With null safety, function type aliases also help express nullable callbacks clearly: `VoidCallback?`.

---

**Q15. Explain Dart's `Zone` and when you would use it.**

**A:** A `Zone` is an execution context that intercepts async operations. Every Dart program runs in the root zone by default.

Use cases:
- **Error handling** — `runZonedGuarded()` catches uncaught async errors (used by Flutter's error reporting).
- **Mocking time** — Override `Timer` and `scheduleMicrotask` in tests.
- **Logging** — Intercept all async events for diagnostics.

Flutter uses zones internally. In production apps, `runZonedGuarded` is commonly used to wrap `runApp()` to catch all unhandled errors and report them to crash reporting services (e.g., Firebase Crashlytics).

---

## 3. State Management

---

**Q1. Compare BLoC, Riverpod, and Provider. When would you choose each?**

**A:**

| | Provider | BLoC | Riverpod |
|---|---|---|---|
| Learning curve | Low | Medium | Medium |
| Testability | Good | Excellent | Excellent |
| Boilerplate | Low | High | Medium |
| Reactivity | Basic | Stream-based | Compile-safe |
| Large teams | OK | Excellent | Excellent |

- **Provider** — Good for smaller apps or teams new to Flutter. Simple DI and state sharing. Limited reactivity.
- **BLoC** — Best for large teams needing strict separation of UI and business logic. Events in, states out. Highly testable. More boilerplate.
- **Riverpod** — Compile-safe, no `BuildContext` required, excellent for complex dependency graphs. Preferred for new projects due to its flexibility and testability without context.

---

**Q2. What is the difference between `Cubit` and `Bloc`?**

**A:**
- **Cubit** — Simplified version of BLoC. Emits states directly via methods. No events.
- **BLoC** — Full event-driven pattern. Events are dispatched; the BLoC maps them to states using `on<Event>()`.

Use `Cubit` for simpler state (e.g., a counter, a toggle). Use `BLoC` when you need to trace specific user intents (events), log them, or handle complex event transformations (e.g., debouncing search input with `EventTransformer`).

---

**Q3. How does Riverpod differ from Provider and what problems does it solve?**

**A:** Riverpod was created by the same author as Provider to fix its fundamental limitations:

- **No `BuildContext` required** — Providers are global and can be read anywhere (including non-widget code).
- **Compile-time safety** — No runtime `ProviderNotFoundException`.
- **Provider overrides** — Easy to override for testing.
- **`ref.watch` / `ref.read` / `ref.listen`** — Fine-grained reactivity.
- **`AsyncNotifier` / `FutureProvider`** — First-class async state handling.
- **Auto-dispose** — Providers clean up automatically when no longer watched.

---

**Q4. Explain the BLoC pattern's event transformer and give a use case.**

**A:** Event transformers control how events are processed in a BLoC. The default is sequential (concurrent in BLoC 8+).

Common transformers from `bloc_concurrency`:
- `sequential()` — Process one event at a time. Default.
- `droppable()` — Ignore new events if one is already processing. Good for button taps.
- `restartable()` — Cancel in-progress handler when a new event arrives. Perfect for search — each keystroke cancels the previous request.
- `concurrent()` — Process all events in parallel.

```dart
on<SearchEvent>(_onSearch, transformer: restartable());
```

---

**Q5. How do you handle complex state with multiple async fields (loading, data, error)?**

**A:** The cleanest approach is to model state as a sealed class:

```dart
sealed class DataState<T> {}
class Loading<T> extends DataState<T> {}
class Success<T> extends DataState<T> { final T data; ... }
class Failure<T> extends DataState<T> { final String error; ... }
```

In Riverpod, `AsyncValue<T>` does this automatically with `.when(data, loading, error)`. In BLoC, define explicit states. Avoid using multiple boolean flags (`isLoading`, `hasError`) — they create invalid state combinations (both true at once).

---

**Q6. What is `select` in Riverpod and why is it important?**

**A:** `ref.watch(provider.select((state) => state.username))` subscribes only to a specific part of a state object. The widget only rebuilds when that specific field changes — not when any field in the state changes.

This is a critical performance optimization. Without `select`, a widget watching a large state object rebuilds on every state change, even for unrelated fields.

---

**Q7. How do you share state between screens that are not in the same widget subtree?**

**A:**
- **Riverpod** — Providers are global. Any widget can watch any provider regardless of tree position.
- **BLoC** — Use `BlocProvider` at a high level (e.g., in the router or app root) so both screens can access it.
- **Provider** — Same as BLoC; place the `ChangeNotifierProvider` above both routes.
- **GetIt** — Register as a singleton; access from anywhere without context.

The key insight is that state needing to be shared across routes should live *above* the navigator, not inside a subtree.

---

**Q8. What is the difference between `watch`, `read`, and `listen` in Riverpod?**

**A:**
- `ref.watch(provider)` — Subscribes to the provider. Widget rebuilds when the value changes. Use inside `build()`.
- `ref.read(provider)` — Reads the current value once without subscribing. Use in callbacks (e.g., `onPressed`). Using `watch` in callbacks is a mistake.
- `ref.listen(provider, callback)` — Executes a callback when the value changes without rebuilding the widget. Use for side effects like showing a snackbar.

---

**Q9. How do you test a BLoC?**

**A:** Use the `bloc_test` package:

```dart
blocTest<CounterBloc, CounterState>(
  'emits [1] when IncrementEvent is added',
  build: () => CounterBloc(),
  act: (bloc) => bloc.add(IncrementEvent()),
  expect: () => [CounterState(count: 1)],
);
```

BLoC is highly testable because it's pure: given an event, verify the emitted states. Mock dependencies (repositories) using `mocktail`. Test error scenarios by injecting failing mocks.

---

**Q10. What is `StateNotifier` vs `ChangeNotifier`?**

**A:**
- `ChangeNotifier` — Mutable; call `notifyListeners()` after mutating state. Easy to accidentally mutate state from outside. Less predictable.
- `StateNotifier<T>` — Immutable state. State is replaced entirely via `state = newState`. No external mutation possible. More predictable and testable. Used in Riverpod.

Prefer `StateNotifier` (or `Notifier` in Riverpod 2.x) for new code — immutable state is easier to reason about.

---

**Q11. How do you prevent unnecessary widget rebuilds when using Provider?**

**A:**
- Use `context.select<T, R>((value) => value.field)` to subscribe to only a specific field.
- Use `Consumer` widget scoped to the smallest subtree that needs the data.
- Avoid calling `context.watch()` at the top of a large widget tree.
- Use `const` widgets for subtrees that never depend on the provider.

---

**Q12. What is the purpose of `ProviderScope` in Riverpod?**

**A:** `ProviderScope` is the root container for all Riverpod providers. It must wrap the app. It:
- Stores the state of all providers.
- Allows provider overrides (critical for testing and flavors).
- Can be scoped to subtrees for overriding specific values (e.g., providing a specific `itemId` to a list item widget).

In tests: `ProviderScope(overrides: [myProvider.overrideWithValue(mock)])` injects mocks without any DI framework.

---

**Q13. Explain the concept of "lifting state up" and when it becomes problematic.**

**A:** Lifting state up means moving state to the closest common ancestor of widgets that need it. It works well for local, simple cases. It becomes problematic when:

- State must be shared across deeply nested widgets (prop drilling).
- State needs to be accessible from multiple unrelated subtrees.
- State outlives the widget (e.g., persists across route changes).

At these points, move to a proper state management solution (BLoC, Riverpod, etc.) to decouple state from widget hierarchy.

---

**Q14. How do you handle state hydration (persisting and restoring state)?**

**A:** Common patterns:
- **`hydrated_bloc`** — Automatically persists and restores BLoC/Cubit state to local storage.
- **Riverpod** — Implement persistence in the `Notifier`'s build method: read from `SharedPreferences`/`Hive` on startup, write on state change.
- **`shared_preferences` / `hive` / `isar`** — Lower-level persistence; wire up manually in repositories.

Key concern: async initialization. Use `AsyncNotifier` in Riverpod or an init event in BLoC to handle the loading phase before state is restored.

---

**Q15. What are the tradeoffs of using `GetX` for state management?**

**A:** GetX combines state management, DI, and navigation in one package.

Pros: Very low boilerplate, rapid development.

Cons:
- Anti-pattern heavy: mixes concerns that should be separated.
- Minimal testability: reactive state is tightly coupled to the framework.
- Obscures the widget lifecycle (no clear build/rebuild contract).
- Community considers it "magic" — hard to debug and maintain at scale.
- Not officially recommended by the Flutter team.

For production apps at scale, BLoC or Riverpod are strongly preferred.

---

## 4. Architecture

---

**Q1. Explain Clean Architecture in the context of a Flutter app.**

**A:** Clean Architecture divides the app into three layers with strict dependency rules (outer layers depend on inner, never the reverse):

- **Domain layer** — Pure Dart. Entities, use cases, and abstract repository interfaces. Zero Flutter or third-party dependencies. The business heart of the app.
- **Data layer** — Implements repository interfaces. Contains data sources (API, local DB), DTOs, and mappers (DTO → Entity).
- **Presentation layer** — Flutter widgets + state management (BLoC/Riverpod). Calls use cases; displays state.

Benefits: testability (domain is testable in pure Dart), replaceability (swap Firebase for a REST API without touching the domain), and clear ownership boundaries in teams.

---

**Q2. What is the Repository pattern and why is it important?**

**A:** The Repository pattern abstracts data sources behind an interface. The domain layer defines `abstract class UserRepository { Future<User> getUser(String id); }`. The data layer implements it.

Benefits:
- Business logic never depends on implementation details (HTTP, SQLite, etc.).
- Easy to swap data sources (mock in tests, change backend in production).
- Single source of truth: the repository decides whether to use cache or network.

---

**Q3. What is the difference between a Use Case and a Service?**

**A:**
- **Use Case (Interactor)** — Represents a single business action (e.g., `GetUserUseCase`, `PlaceOrderUseCase`). One class, one method, one responsibility. Pure domain logic.
- **Service** — A broader utility class that may coordinate multiple operations. More common in backend architecture. In Flutter Clean Architecture, prefer use cases over services for domain logic.

Use cases make code highly readable: the class name reads like a requirement.

---

**Q4. How do you structure a large Flutter project?**

**A:** Two common approaches:

**Feature-first:**
```
lib/
  features/
    auth/
      data/
      domain/
      presentation/
    home/
      ...
  core/
    network/
    di/
```

**Layer-first:**
```
lib/
  data/
  domain/
  presentation/
```

Feature-first scales better for large teams — each feature is a self-contained module. Layer-first is simpler for small apps. Senior developers prefer feature-first with a `core/` directory for shared concerns (network, DI, theming, routing).

---

**Q5. How do you handle dependency injection in Flutter?**

**A:** Common approaches:

- **`get_it` + `injectable`** — Most popular. `get_it` is a service locator; `injectable` generates registration code via annotations. Simple, performant, no context required.
- **Riverpod** — Providers ARE the DI system. Dependencies are declared via `ref.watch`.
- **Manual DI** — Pass dependencies through constructors. Verbose but transparent.

For testing, `get_it` supports named instances and overrides. Always register by interface, not implementation.

---

**Q6. What is the difference between a Service Locator and Dependency Injection?**

**A:**
- **Service Locator** (`get_it`) — Classes actively pull dependencies from a global registry. Simpler setup but hides dependencies (hard to see what a class depends on from its constructor).
- **True DI** — Dependencies are pushed into classes via constructor. Dependencies are explicit and visible. Better for testability and code clarity.

In Flutter, `get_it` is widely used for practicality, but constructors should still declare dependencies explicitly (with `get_it` populating them at the composition root).

---

**Q7. How do you handle navigation in a large Flutter app?**

**A:** Options:

- **`go_router`** — Declarative, URL-based, supports deep linking and nested navigation. Current Flutter-recommended solution.
- **`auto_route`** — Code-generated routes with type-safe arguments. Great for large teams.
- **Navigator 2.0 (Router API)** — Low-level, full control, but complex to implement manually.

For large apps: use `go_router` or `auto_route`. Define routes in a centralized `AppRouter` class. Pass route data via typed parameters, not untyped arguments maps. Integrate with deep linking and authentication state via router redirects.

---

**Q8. How do you approach error handling at the architecture level?**

**A:** Use a `Result` or `Either` type to make errors explicit:

```dart
typedef Result<T> = Either<Failure, T>;
```

- Repositories return `Result<T>` instead of throwing.
- Use cases propagate `Result<T>` to the presentation layer.
- The presentation layer maps failures to user-facing messages.

This eliminates surprise exceptions, makes error paths visible in the type system, and forces the UI to handle both success and failure. The `dartz` or `fpdart` packages provide `Either`.

---

**Q9. What is SOLID in the context of Flutter development?**

**A:**
- **S** — Each class has one reason to change. BLoC only handles state; repository only handles data access.
- **O** — Extend behavior without modifying existing code. Add new use cases without touching old ones.
- **L** — Subtypes must be substitutable. A `MockUserRepository` must behave like a real one.
- **I** — Prefer small, specific interfaces over fat ones. `ReadUserRepository` vs `WriteUserRepository`.
- **D** — Depend on abstractions. BLoC depends on `abstract UserRepository`, not `FirebaseUserRepository`.

---

**Q10. How do you implement feature flags in a Flutter architecture?**

**A:**
- Define a `FeatureFlagService` interface in the domain layer.
- Implement it in the data layer (local config, Firebase Remote Config, LaunchDarkly).
- Inject into use cases or presentation layer.
- For UI toggling: check flags in the presentation layer only, not in business logic.

Remote feature flags allow shipping disabled code and enabling it without a release. Combine with flavors for dev/staging/prod variants.

---

**Q11. What are app flavors in Flutter and how do you set them up?**

**A:** Flavors (build variants) allow different configurations for dev/staging/prod from the same codebase.

Setup:
- **Android** — `productFlavors` in `build.gradle`.
- **iOS** — Separate schemes/configurations in Xcode.
- **Flutter** — Use `--flavor` flag and `--dart-define` for config values.
- **`flutter_flavorizr`** — Automates setup across platforms.

Each flavor can have different: app name, bundle ID, API endpoints, Firebase project, icons. Use a `Config` class populated via `dart-define` or environment files.

---

**Q12. How do you implement offline-first architecture in Flutter?**

**A:**
1. **Local DB** — Use `isar`, `drift`, or `hive` as the single source of truth for the UI.
2. **Repository pattern** — Repository reads from local DB, syncs with remote in background.
3. **Sync strategy** — On app start and connectivity restoration, fetch remote data and update local DB, triggering reactive UI updates.
4. **Conflict resolution** — Timestamp-based or server-wins strategies.
5. **Connectivity monitoring** — `connectivity_plus` to detect online/offline state.

The UI always reads from local storage, so it's always fast and always available.

---

**Q13. What is the difference between composition and inheritance in widget design?**

**A:** Flutter strongly favors composition over inheritance. Instead of subclassing widgets, compose them:

```dart
// Instead of: class MyButton extends ElevatedButton
// Do:
class MyButton extends StatelessWidget {
  @override
  Widget build(context) => ElevatedButton(style: ..., child: ...);
}
```

Reasons: Flutter's widget tree is a composition tree by design. Subclassing complex widgets like `StatefulWidget` or `RenderObject` is fragile. Composition is more flexible, readable, and aligned with Flutter's architecture.

---

**Q14. How do you handle app-wide theming and design tokens?**

**A:**
- Define `ThemeData` with a complete color scheme (`ColorScheme`), text theme, and component themes.
- Use `Theme.of(context)` to access tokens — never hardcode colors or font sizes.
- For design tokens beyond `ThemeData` (spacing, border radii), create an `AppTheme` extension or a `ThemeExtension<T>`.
- Support dark/light mode via `ThemeMode` and distinct `ColorScheme` instances.
- For large design systems: generate token files from Figma using tools like `style-dictionary`.

---

**Q15. How do you manage environment configuration securely?**

**A:**
- Use `--dart-define` or `--dart-define-from-file` (Flutter 3.7+) to inject config at build time.
- Never commit secrets to the repo (API keys, Firebase config). Use CI/CD secrets.
- `.env` files should be git-ignored; use `flutter_dotenv` for runtime config in dev only.
- For production secrets: use secure key storage (Keychain/Keystore) or fetch from a backend at runtime.
- Use separate Firebase projects per environment and select via flavor.

---

## 5. Performance

---

**Q1. How do you identify and fix jank in a Flutter app?**

**A:** Jank occurs when frames take longer than the budget (16ms at 60fps, 8ms at 120fps).

Diagnosis:
1. Open **Flutter DevTools** → Performance tab.
2. Enable "Track widget builds" and "Track repaints."
3. Record while reproducing the jank.
4. Look for UI thread or raster thread spikes.

Common fixes:
- **UI thread jank** — Move work off the main isolate (`compute`, `Isolate.run`). Reduce widget rebuilds.
- **Raster thread jank** — Shader compilation (fixed by Impeller). Complex `CustomPainter`. Expensive image decoding. Clip operations with `saveLayer`.

---

**Q2. What causes excessive widget rebuilds and how do you prevent them?**

**A:** Causes:
- Calling `setState` too high in the tree.
- Using `context.watch()` on large state objects without `select`.
- Passing non-`const` widgets as children.
- Using anonymous functions as callbacks (new instance every build).

Fixes:
- Use `const` constructors wherever possible.
- Scope `setState` and state management consumption to the smallest widget.
- Use `select` in Riverpod/Provider.
- Extract stable subtrees into separate widgets with `const`.
- Use `RepaintBoundary` to isolate frequently-updating UI.

---

**Q3. How does `ListView.builder` differ from `ListView` in terms of performance?**

**A:**
- `ListView(children: [...])` — Creates all children at once, even off-screen. Use only for small, fixed lists.
- `ListView.builder(itemBuilder: ...)` — Creates items lazily as they scroll into view. Only the visible items (plus a small cache extent) exist in memory at any time.

For long or infinite lists, always use `ListView.builder`. Combine with `const` item widgets and a `ValueKey` for maximum performance.

---

**Q4. What is the impact of `saveLayer` and when is it called implicitly?**

**A:** `saveLayer` creates an offscreen buffer, composites drawing into it, then blends it back. This is expensive — it allocates GPU memory and prevents layer reuse.

Implicit calls (avoid when possible):
- `Opacity` widget with non-trivial children (use `FadeTransition` or `AnimatedOpacity` instead, or paint opacity directly).
- `ShaderMask`.
- `ColorFilter`.
- `BackdropFilter` (blur).
- `CustomPainter` using `Canvas.saveLayer()`.

Use Flutter DevTools "Highlight oversized images" and the performance overlay to detect these.

---

**Q5. How do you optimize image loading and memory usage in Flutter?**

**A:**
- Use `cached_network_image` to cache network images to disk.
- Specify `cacheWidth` and `cacheHeight` to resize images to display size before decoding — prevents loading a 4K image for a 50x50 thumbnail.
- Use `Image.asset` with appropriately sized assets per screen density (`1x`, `2x`, `3x`).
- For large lists: set `addRepaintBoundaries: true` on `ListView` (default).
- Avoid loading many large images simultaneously — use `precacheImage` for images known to appear soon.
- Monitor with DevTools Memory tab for image memory leaks.

---

**Q6. How do you reduce app startup time?**

**A:**
- **Deferred loading** — Use `deferred as` imports to load dart2js code on demand. Not applicable for AOT but useful for web.
- **Minimize `main()` work** — Defer non-critical initialization (analytics, crash reporting) until after first frame using `WidgetsBinding.instance.addPostFrameCallback`.
- **Reduce asset bundle size** — Compress images, use vector graphics where possible, tree-shake fonts.
- **AOT compilation** — Enabled by default in release builds. Ensure you're profiling release builds, not debug.
- **Splash screen** — Use native splash (Android 12 splash API, iOS `LaunchScreen.storyboard`) to fill the gap before Flutter renders.

---

**Q7. What is tree shaking in Flutter and Dart?**

**A:** Tree shaking removes unused code from the final binary during AOT compilation. Dart's compiler analyzes which functions and classes are actually reachable from `main()` and eliminates the rest.

Implications:
- Large packages only contribute their used code.
- Avoid dynamic dispatch patterns that defeat tree shaking.
- For fonts: `flutter` tool tree-shakes unused glyphs from font files, significantly reducing bundle size.
- Check app size with `flutter build apk --analyze-size`.

---

**Q8. How do you use `compute()` correctly and what are its limitations?**

**A:** `compute(function, argument)` runs a function in a separate isolate and returns the result as a Future.

Correct use:
```dart
final parsed = await compute(jsonDecode, rawJsonString);
```

Limitations:
- The function must be a top-level or static function (closures can't be sent across isolates in all cases).
- Arguments and return values are copied (serialized) — don't pass huge objects unnecessarily.
- Spinning up an isolate has overhead (~2–5ms). For very fast operations, the overhead outweighs the benefit.
- No shared memory — you can't pass `Stream`s or `ChangeNotifier`s.

---

**Q9. What tools do you use for profiling a Flutter app?**

**A:**
- **Flutter DevTools** — Primary tool: Performance tab (frame chart, timeline), Memory tab (heap snapshots, allocation tracking), Widget Inspector, Network tab.
- **Performance overlay** — `showPerformanceOverlay: true` in `MaterialApp`. Shows UI and raster thread frame times in real time.
- **`dart:developer` Timeline** — Add custom trace events: `Timeline.startSync('name')` / `Timeline.finishSync()`.
- **Observatory** — Low-level Dart VM profiler.
- **Xcode Instruments / Android Studio Profiler** — For native/platform-specific profiling.

Always profile on a physical device in release/profile mode — never on a simulator in debug mode.

---

**Q10. What is the difference between profile mode and release mode in Flutter?**

**A:**
- **Debug mode** — JIT compilation, asserts enabled, hot reload works. Very slow — not representative of real performance.
- **Profile mode** — AOT compilation, most debug overhead removed, but `debugger` and `observatory` still connected. Use for accurate performance measurement.
- **Release mode** — Fully optimized AOT. All debugging disabled. Smallest binary. Use for production.

Rule: always profile in profile mode on a real device. Debug mode is 2–10x slower than release.

---

**Q11. How do you handle large JSON parsing without blocking the UI?**

**A:**
1. Use `compute()` for one-shot parsing: `await compute(jsonDecode, jsonString)`.
2. For streaming large JSON: use `dart:convert`'s `utf8.decoder` piped to a `JsonDecoder` as a stream transformer.
3. For very large datasets, consider binary formats (Protocol Buffers, MessagePack) to reduce parse time.
4. Use `Isolate.run()` (Dart 3) for cleaner one-shot offloading:
   ```dart
   final data = await Isolate.run(() => jsonDecode(rawString));
   ```

---

**Q12. What are the performance implications of using `Opacity` vs `AnimatedOpacity` vs `FadeTransition`?**

**A:**
- `Opacity(opacity: 0.5)` with a complex subtree — calls `saveLayer`, creating an offscreen buffer. Expensive.
- `AnimatedOpacity` — Same issue during animation if the child is complex.
- `FadeTransition` — Uses the Opacity layer at the compositing level, not `saveLayer`. No offscreen buffer. Preferred for animations.
- For a static semi-transparent widget: use `Color.withOpacity()` directly, or apply opacity to individual paints rather than the whole subtree.

---

**Q13. How do you optimize `CustomPainter` performance?**

**A:**
- Implement `shouldRepaint()` correctly — return `false` when nothing affecting the painting has changed. Default returns `true`, causing repaint every build.
- Use `shouldRebuildSemantics()` to skip semantics rebuild.
- Avoid `canvas.saveLayer()` inside paint unless necessary.
- Cache complex `Path` and `Paint` objects as instance variables — don't recreate them every paint call.
- Wrap in `RepaintBoundary` to isolate its repaints from the rest of the UI.

---

**Q14. What is "overdraw" and how does Flutter handle it?**

**A:** Overdraw is when pixels are painted multiple times in a single frame. It wastes GPU fill rate.

Flutter mitigates overdraw through the Skia/Impeller rendering pipeline, which can skip drawing of fully occluded layers. However, transparency (`saveLayer`, `Opacity`) forces Skia to paint all layers.

Flutter doesn't have Android's GPU overdraw visualization directly, but DevTools' raster thread performance and frame time are indicators. Reduce transparent layering and unnecessary stacked widgets.

---

**Q15. How do you reduce the release binary size of a Flutter app?**

**A:**
- Build with `--split-debug-info` to separate debug symbols from the binary.
- Enable R8/ProGuard on Android: `--obfuscate` + `--split-debug-info`.
- Use `flutter build apk --split-per-abi` — separate APKs for arm32, arm64, x64 instead of one fat APK.
- Compress and resize images; use `WebP` format.
- Tree-shake fonts: specify only needed glyphs.
- Audit dependencies — remove unused packages.
- Use `flutter build apk --analyze-size` to inspect what's taking space.

---

## 6. Platform Channels & Native

---

**Q1. What are the three types of platform channels in Flutter?**

**A:**
- **`MethodChannel`** — Request/response pattern. Flutter calls a named method on the native side and awaits a result. Best for one-off operations (get battery level, launch camera).
- **`EventChannel`** — Stream of events from native to Flutter. Best for continuous data (sensor updates, connectivity changes).
- **`BasicMessageChannel`** — Two-way stream of arbitrary messages. Less common; used for custom codecs or continuous bidirectional communication.

All channels use a codec to serialize/deserialize data. The default `StandardMessageCodec` supports most primitive types, lists, and maps.

---

**Q2. How do you implement a `MethodChannel` on both Flutter and Android sides?**

**A:**

**Flutter side:**
```dart
const channel = MethodChannel('com.example/battery');
final int level = await channel.invokeMethod('getBatteryLevel');
```

**Android (Kotlin):**
```kotlin
MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.example/battery")
  .setMethodCallHandler { call, result ->
    if (call.method == "getBatteryLevel") {
      result.success(getBatteryLevel())
    } else {
      result.notImplemented()
    }
  }
```

Always handle the `notImplemented` case. Run native calls on the main thread as required by platform APIs.

---

**Q3. How do you integrate an existing native SDK (e.g., a proprietary analytics SDK) into Flutter?**

**A:**
1. Add the native SDK to `android/` (Gradle dependency) and `ios/` (CocoaPods or xcframework).
2. Create a Flutter plugin (or inline platform channel code in the app).
3. Implement `MethodChannel` handlers in the native layer that call SDK methods.
4. Create a Dart-side wrapper class that abstracts the channel calls behind a clean API.
5. Handle both platforms (Android + iOS) plus a stub/mock for tests.

For complex SDKs: create a proper Flutter plugin package with platform implementations.

---

**Q4. How do you write a Flutter plugin that supports federation?**

**A:** A federated plugin splits into packages:
- **App-facing package** (`my_plugin`) — The public Dart API. Depends on platform interface.
- **Platform interface** (`my_plugin_platform_interface`) — Abstract class defining the contract.
- **Platform implementations** (`my_plugin_android`, `my_plugin_ios`) — Concrete implementations using platform channels or FFI.

This allows different teams to maintain platform implementations independently, and allows end users to swap implementations. It's the official Flutter plugin architecture for `pub.dev` plugins.

---

**Q5. What is FFI (Foreign Function Interface) and when would you use it over `MethodChannel`?**

**A:** `dart:ffi` allows calling native C functions directly from Dart without going through the platform channel message-passing overhead.

Use FFI when:
- Calling C/C++ libraries (e.g., OpenCV, SQLite, crypto).
- Performance is critical — FFI is significantly faster than `MethodChannel` for high-frequency calls.
- Working with native structs and memory directly.

`MethodChannel` is better for calling platform-specific APIs (UIKit, Android SDK) since those are not C APIs.

---

**Q6. What is Pigeon and what problem does it solve?**

**A:** Pigeon is a code generation tool by the Flutter team that generates type-safe platform channel code in Dart, Kotlin/Java, and Swift/ObjC from a single definition file.

Problem it solves: `MethodChannel` uses `Map<String, dynamic>` — no compile-time type safety. Mistakes are caught at runtime.

With Pigeon: define your API in Dart with types; generate strongly-typed code for all platforms. Method name mismatches and type errors are caught at compile time.

---

**Q7. How do you run native code on a background thread when using `MethodChannel`?**

**A:** By default, `MethodChannel` handlers are called on the platform's main thread. For heavy work:

**Android:**
```kotlin
channel.setMethodCallHandler { call, result ->
  executor.execute {
    val value = doHeavyWork()
    Handler(Looper.getMainLooper()).post { result.success(value) }
  }
}
```

**iOS:**
```swift
DispatchQueue.global(qos: .userInitiated).async {
  let value = self.doHeavyWork()
  DispatchQueue.main.async { result(value) }
}
```

The result callback must be called on the main thread.

---

**Q8. How do you add a native view (e.g., a MapView) to a Flutter screen?**

**A:** Use Platform Views:
- `AndroidView` / `UiKitView` — Embed native `View`/`UIView` in the Flutter widget tree.
- Hybrid Composition (Android) — Embeds native views in the Flutter hierarchy. Better compatibility, slightly more overhead.
- Virtual Display (Android) — Renders native view into a virtual display. Faster, but input handling issues.

For maps: `google_maps_flutter` uses Platform Views. Caveats: Platform Views are expensive (render on a separate thread), add input handling complexity, and can cause z-index issues with Flutter overlays.

---

**Q9. How do you handle permissions in Flutter?**

**A:** Use the `permission_handler` package:

```dart
final status = await Permission.camera.request();
if (status.isGranted) { ... }
```

Best practices:
- Request permissions at the moment of use (not on startup).
- Check `isPermanentlyDenied` and guide user to Settings if needed.
- On iOS: configure `Info.plist` usage descriptions — missing them causes App Store rejection.
- On Android 13+: granular media permissions replace broad storage permission.

---

**Q10. What is the difference between `Isolate` and a native background service?**

**A:**
- **Dart Isolate** — Runs within the Flutter process. Killed when the app goes to background on most platforms. Not suitable for persistent background work.
- **Native background service** — OS-managed (WorkManager on Android, BGTaskScheduler on iOS). Can run when the app is in background or terminated.

For background processing in Flutter: use `flutter_background_service` or `workmanager` which bridge Dart execution within native background service contexts.

---

**Q11. How do you handle deep links in a Flutter app?**

**A:**
1. Configure URL schemes (iOS `Info.plist`) and intent filters (Android `AndroidManifest.xml`).
2. Use `go_router` — it has built-in deep link support via `GoRouter(initialLocation: ..., routes: ...)`.
3. Or use `uni_links` / `app_links` to listen to incoming link streams.
4. Handle both cold start (app launched from link) and warm start (app in background receives link) separately.
5. Test with `adb shell am start -a android.intent.action.VIEW -d "myapp://route"`.

---

**Q12. How do you implement in-app purchases in Flutter?**

**A:** Use `in_app_purchase` (official Flutter package):

1. Set up products in App Store Connect and Google Play Console.
2. Initialize `InAppPurchase.instance`.
3. Listen to `purchaseStream` for purchase updates.
4. Call `buyNonConsumable` or `buyConsumable`.
5. Validate receipts server-side — never trust client-side validation alone.
6. Handle restore purchases for non-consumables.

Key concern: always verify transactions on your backend against Apple/Google's receipt validation APIs before granting access.

---

**Q13. How do you configure push notifications in Flutter?**

**A:** Use `firebase_messaging` (FCM):

1. Configure Firebase on iOS (APNs key/certificate) and Android.
2. Request notification permission (`firebase_messaging.requestPermission()`).
3. Handle foreground messages via `FirebaseMessaging.onMessage`.
4. Handle background messages via `FirebaseMessaging.onBackgroundMessage` (top-level function, runs in separate isolate).
5. Handle notification taps via `getInitialMessage()` (cold start) and `onMessageOpenedApp` (background).
6. For local notifications: use `flutter_local_notifications`.

---

**Q14. What is the purpose of `WidgetsFlutterBinding.ensureInitialized()` and when is it required?**

**A:** It initializes the Flutter engine binding before `runApp()`. Required when you need to call Flutter services before the widget tree is built — typically in `main()`:

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(MyApp());
}
```

Without it, calling platform channel code or async Flutter APIs before `runApp()` throws a `ServicesBinding not initialized` error. Whenever `main()` is `async` and accesses Flutter APIs before `runApp`, call this first.

---

**Q15. How do you implement biometric authentication in Flutter?**

**A:** Use `local_auth`:

```dart
final auth = LocalAuthentication();
final canCheck = await auth.canCheckBiometrics;
if (canCheck) {
  final authenticated = await auth.authenticate(
    localizedReason: 'Authenticate to continue',
    options: AuthenticationOptions(biometricOnly: true),
  );
}
```

Considerations:
- Check `getAvailableBiometrics()` to know what's available (fingerprint, face).
- Handle `PlatformException` for locked out, not enrolled, not available.
- For sensitive operations: pair with server-side session tokens, not just local biometric gate.
- iOS requires `NSFaceIDUsageDescription` in `Info.plist`.

---

## 7. Testing

---

**Q1. What are the three types of tests in Flutter and when do you use each?**

**A:**
- **Unit tests** — Test a single function, class, or use case in isolation. Fast, no Flutter framework needed. Use for: business logic, repositories, use cases, mappers, BLoCs.
- **Widget tests** — Test a widget in a simulated Flutter environment. No real device needed. Use for: individual widget behavior, UI rendering, user interactions.
- **Integration tests** — Test the full app on a real device/emulator. Slow. Use for: critical user flows, end-to-end scenarios.

The ideal ratio: many unit tests, moderate widget tests, few integration tests (test pyramid).

---

**Q2. How do you mock dependencies in Flutter tests?**

**A:** Use `mocktail` (preferred) or `mockito`:

```dart
class MockUserRepository extends Mock implements UserRepository {}

final mock = MockUserRepository();
when(() => mock.getUser('1')).thenAnswer((_) async => User(id: '1'));
```

Key practices:
- Always mock by interface, not concrete class.
- Use `verify(() => mock.method()).called(1)` to assert calls.
- Use `throwsA(isA<Exception>())` to test error paths.
- `mocktail` requires no code generation; `mockito` requires `@GenerateMocks` and `build_runner`.

---

**Q3. How do you write a widget test for a form with validation?**

**A:**
```dart
testWidgets('shows error when email is invalid', (tester) async {
  await tester.pumpWidget(MaterialApp(home: LoginForm()));
  
  await tester.enterText(find.byType(TextFormField).first, 'invalid');
  await tester.tap(find.text('Submit'));
  await tester.pump(); // trigger rebuild
  
  expect(find.text('Invalid email'), findsOneWidget);
});
```

Key methods: `tester.pump()` (one frame), `tester.pumpAndSettle()` (until no more frames — use for animations), `tester.enterText()`, `tester.tap()`, `find.byType()`, `find.byKey()`, `find.text()`.

---

**Q4. What are golden tests and how do you use them?**

**A:** Golden tests compare a widget's rendered output to a stored "golden" PNG file. They catch unintended visual regressions.

```dart
testWidgets('matches golden', (tester) async {
  await tester.pumpWidget(const MyButton(label: 'Save'));
  await expectLater(find.byType(MyButton), matchesGoldenFile('goldens/my_button.png'));
});
```

Generate/update goldens: `flutter test --update-goldens`.

Considerations: goldens are pixel-exact — font rendering differences across platforms cause false failures. Use `alchemist` or `golden_toolkit` for multi-device golden testing and to handle cross-platform rendering differences.

---

**Q5. How do you test a BLoC with `bloc_test`?**

**A:**
```dart
blocTest<LoginBloc, LoginState>(
  'emits [loading, success] when login succeeds',
  build: () {
    when(() => mockRepo.login(any(), any())).thenAnswer((_) async => user);
    return LoginBloc(mockRepo);
  },
  act: (bloc) => bloc.add(LoginSubmitted(email: 'a@b.com', password: '123')),
  expect: () => [LoginLoading(), LoginSuccess(user)],
);
```

Test both happy paths and error paths. Verify that error events emit the correct failure states. Use `setUp` to reinitialize mocks between tests.

---

**Q6. How do you test asynchronous code in Flutter?**

**A:**
- `async/await` in test bodies — `testWidgets` and `test` both support `async`.
- `pumpAndSettle()` — Waits for all animations and async operations triggered by the widget to complete.
- `fake_async` — Control time in tests. Advance time programmatically to test debounces, timers, and delays without waiting real time.
- `Stream` testing — Use `emitsInOrder`, `emitsError` matchers with `expectLater(stream, ...)`.

---

**Q7. What is test coverage and how do you generate it in Flutter?**

**A:**
```bash
flutter test --coverage
genhtml coverage/lcov.info -o coverage/html
```

`lcov.info` is generated in the `coverage/` directory. Use `genhtml` (from `lcov`) to generate an HTML report.

Senior guidance: 100% coverage is not the goal. Aim for meaningful coverage of business logic and critical paths. Coverage of `build()` methods is less valuable than coverage of BLoC logic and repository error handling.

---

**Q8. How do you test navigation in Flutter?**

**A:**
```dart
testWidgets('navigates to home on login success', (tester) async {
  await tester.pumpWidget(MaterialApp(
    routes: {'/home': (_) => const HomeScreen()},
    home: const LoginScreen(),
  ));
  // Simulate successful login
  await tester.tap(find.text('Login'));
  await tester.pumpAndSettle();
  expect(find.byType(HomeScreen), findsOneWidget);
});
```

For `go_router`: provide a test router with `GoRouter` and verify `router.location`. Use `NavigatorObserver` to assert route events without checking widget presence.

---

**Q9. What is `setUp`, `setUpAll`, `tearDown`, and `tearDownAll` in Flutter tests?**

**A:**
- `setUp` — Runs before EACH test. Use for initializing fresh instances of mocks and objects.
- `setUpAll` — Runs ONCE before all tests in a group. Use for expensive one-time setup (e.g., initializing a real DB).
- `tearDown` — Runs after EACH test. Use for cleanup (closing streams, resetting state).
- `tearDownAll` — Runs ONCE after all tests. Use for releasing expensive resources.

Best practice: prefer `setUp` over `setUpAll` — shared state between tests causes order-dependent failures.

---

**Q10. How do you test a repository that makes HTTP calls?**

**A:** Use `mocktail` to mock the HTTP client, or use `http`'s `MockClient`:

```dart
final client = MockClient((request) async {
  return Response('{"id": "1"}', 200);
});
final repo = UserRepository(httpClient: client);
final user = await repo.getUser('1');
expect(user.id, '1');
```

Alternatively, use `nock` or a local HTTP server. Never make real HTTP calls in unit/widget tests — they're slow, flaky, and environment-dependent.

---

**Q11. How do you handle `SharedPreferences` in tests?**

**A:**
```dart
setUp(() {
  SharedPreferences.setMockInitialValues({'key': 'value'});
});
```

`setMockInitialValues` sets up an in-memory mock for the platform channel. Alternatively, abstract `SharedPreferences` behind an interface (`LocalStorageService`) and mock it with `mocktail`.

Abstracting platform dependencies behind interfaces is the cleanest approach — it keeps business logic testable without platform setup.

---

**Q12. What is integration testing in Flutter and how do you run it?**

**A:** Integration tests run on a real device or emulator and test the full app stack. Located in `integration_test/`.

```dart
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('login flow', (tester) async {
    app.main();
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(Key('email')), 'test@example.com');
    // ...
  });
}
```

Run: `flutter test integration_test/`. Run on Firebase Test Lab or BrowserStack for device matrix testing in CI.

---

**Q13. How do you test a `StreamBuilder` widget?**

**A:**
```dart
testWidgets('shows data from stream', (tester) async {
  final controller = StreamController<int>();
  await tester.pumpWidget(MaterialApp(
    home: StreamBuilder<int>(
      stream: controller.stream,
      builder: (ctx, snap) => snap.hasData
          ? Text('${snap.data}')
          : const CircularProgressIndicator(),
    ),
  ));
  expect(find.byType(CircularProgressIndicator), findsOneWidget);
  
  controller.add(42);
  await tester.pump();
  expect(find.text('42'), findsOneWidget);
  
  await controller.close();
});
```

Always close the `StreamController` in `tearDown` to avoid stream leak warnings.

---

**Q14. How do you write tests for code that uses `DateTime.now()`?**

**A:** Abstract time behind an interface:

```dart
abstract class Clock {
  DateTime get now;
}
class SystemClock implements Clock {
  DateTime get now => DateTime.now();
}
class FakeClock implements Clock {
  final DateTime fixedTime;
  FakeClock(this.fixedTime);
  DateTime get now => fixedTime;
}
```

Inject `Clock` into classes that need current time. In tests, pass `FakeClock(DateTime(2024, 1, 1))`. This makes time-dependent logic fully deterministic and testable.

---

**Q15. What is the difference between `find.byType`, `find.byKey`, `find.text`, and `find.byWidgetPredicate`?**

**A:**
- `find.byType(MyWidget)` — Finds all widgets of a specific type. Use when there's only one instance.
- `find.byKey(Key('submit'))` — Finds by key. More stable than type/text for UI that may change. Recommended for test-specific targeting.
- `find.text('Submit')` — Finds widgets displaying exact text. Brittle if text changes.
- `find.byWidgetPredicate((w) => w is Text && (w as Text).data!.contains('Error'))` — Custom predicate for complex matching. Use when other finders are too broad or narrow.

Best practice: assign `Key`s to critical interactive elements specifically for testing.

---

*End of Q&A Guide — 105 Questions*

---

> 💡 **Tips for the interview:**
> - Always explain the "why," not just the "what."
> - Mention tradeoffs — senior roles expect you to know when NOT to use something.
> - Use real examples from your own projects when possible.
> - Ask clarifying questions before answering system design questions.
