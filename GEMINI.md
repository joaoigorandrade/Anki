# **Modern SwiftUI Project Guidelines**

## **1. Comprehensible Code**

* Use clear, expressive naming for variables, views, models, and state.
* Prefer small, focused views and functions.
* Structure logic to reflect domain meaning rather than implementation details.
* Leverage the Swift type system to communicate intent.
* Maintain a predictable, unidirectional data flow.

## **2. Low Coupling**

* Depend on abstractions rather than concrete implementations.
* Avoid mixing networking, storage, and UI logic inside SwiftUI views.
* Keep navigation concerns separated from view structure.
* Provide data to views rather than letting them fetch or produce it.

---

## **3. High Cohesion**

* Each type or file must have a single, clear responsibility.
* Organize code by feature or domain instead of technical type.
* Prevent view models or services from becoming overly complex.
* Ensure views handle rendering, view models manage state and actions, and services manage data operations.

---

## **4. Easy Maintenance**

* Favor composition over inheritance.
* Build reusable UI components and modular logic.
* Use SwiftUI-native tools such as state containers and environment values.
* Keep business rules inside logic layers, not inside view modifiers or animations.
* Apply consistent naming conventions and directory structures.
* Ensure each module can evolve independently.

---

## **5. No Comments in Code**

* Write code that is self-explanatory through naming, structure, and clarity.
* Avoid inline comments entirely.
* Rewrite ambiguous or complex sections rather than documenting them.
* Allow exceptions only for legal headers or public API documentation when required.

---

## **6. Modern SwiftUI Architecture Principles**

* Use the latest Swift language capabilities (e.g., structured concurrency, macros).
* Adopt Swift Concurrency (`async/await`, actors) for predictable async flows.
* Prefer value types for models and state.
* Minimize `ObservableObject` usage in favor of `@State`, `@Binding`, `@StateObject`, or `@Observable` when appropriate.
* Keep heavy logic outside the `body` property.
* Adopt a consistent architecture such as MVVM, Clean Architecture, or TCA-inspired patterns.

---

## **7. State Management Discipline**

* Maintain a single source of truth for each state variable.
* Derive secondary values from primary state rather than duplicating data.
* Restrict mutation to dedicated, predictable locations.
* Avoid passing state deeply when it belongs at a higher level in the hierarchy.

---

## **8. Performance and Efficiency**

* Keep view bodies lightweight and free from expensive operations.
* Prevent unnecessary view re-renders through proper state structuring.
* Use `.task`, `.onAppear`, and `.onChange` carefully to avoid unintended repeated work.
* Favor immutable models whenever possible.

---

## **9. Consistent UI/UX Patterns**

* Define a reusable design system with consistent typography, colors, and spacing.
* Keep animations predictable, smooth, and purposeful.
* Build shared components to maintain consistency across the app.
* Ensure the user experience remains stable across different device sizes and contexts.

---
