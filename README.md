# BrownfieldPOC

A small but complete demonstration of brownfield React Native integration on
both Android (Kotlin) and iOS (Swift), built on **React Native 0.85.3 with
the New Architecture enabled** — Bridgeless mode, Fabric, and TurboModules
end-to-end.

The POC demonstrates seven brownfield mechanics:

1. **Hosting an RN screen inside a native view hierarchy** (`ReactRootView`
   wrapped by `ReactSurface` on Android, `RCTRootView` produced by
   `RCTRootViewFactory` on iOS).
2. **A single shared JS runtime** (`ReactHost` on Android, `RCTHost` fronted
   by `RCTReactNativeFactory` on iOS) — built once per process, used by
   every RN-hosted screen.
3. **Passing initial data from native to RN** (Bundle on Android, NSDictionary
   on iOS — both become the React component's initial props at mount).
4. **Calling native code from RN** via TurboModules (TS spec → codegen →
   Kotlin/ObjC++ impl, dispatched through JSI directly without bridge
   serialization). Includes both async (Promise) and sync method shapes.
5. **Triggering native UI from JS** (Toast on Android, UIAlertController on
   iOS) — dispatched on the platform UI thread.
6. **Lifecycle forwarding** — explicit on Android (`onHostPause/Resume/Destroy`
   forwarded to `ReactHost`), implicit on iOS (`RCTRootView` listens to
   `UIApplication` notifications itself).
7. **Hardware back-button forwarding** — Android-specific, via
   `DefaultHardwareBackBtnHandler`. JS gets first chance; falls through to
   the host Activity if no JS listener consumes the press.

Plus one bonus mechanic the POC demonstrates that's actually a *consequence*
of mechanic 4, but worth calling out separately:

8. **RN-requested navigation through a native module** — the "Continue
   Shopping" button on the RN screen calls `Nav.dismiss()`, a third
   TurboModule. The native side does the actual `Activity.finish()` /
   `popViewController` so the native nav stack stays the single source of
   truth. JS NEVER touches navigation directly. This is the brownfield
   answer to "how do I navigate from JS?" — you don't, you ASK native to.

---

## How to run

### Prerequisites

- **Node 22+** (this repo was developed on 24.12). `engines.node >= 22.11` in package.json.
- **Java 17 LTS** (required by AGP 8 and the RN Gradle plugin).
- **Xcode 15+** with iOS 17+ SDK (developed against Xcode shipped with iOS 26.2 simulators).
- **Android Studio** with API 35 SDK + a working AVD (we used `Pixel_7a`).
- **CocoaPods** (`gem install cocoapods` or use the bundled Gemfile: `bundle install`).

### Install

```bash
npm install
cd ios && bundle install && bundle exec pod install && cd ..
```

`pod install` runs **codegen** as a script phase — it reads `src/specs/*.ts`
and emits ObjC++ headers (`ios/build/generated/ios/ReactCodegen/BrownfieldPOCSpec/`).
Re-run it after any change to a spec file.

### Run Android

```bash
# In one terminal — Android emulator must be already running
npx react-native run-android
```

Optional sanity checks if things go wrong:

```bash
adb devices                                            # confirm emulator is connected
adb shell getprop sys.boot_completed                   # 1 = ready
adb logcat -s CartModule ReactNative:V                 # filter to relevant logs
```

### Run iOS

```bash
npx react-native run-ios --simulator="iPhone 16 Pro"
```

To watch native NSLog output:

```bash
xcrun simctl spawn booted log stream --predicate 'process == "BrownfieldPOC"'
```

---

## The architecture in plain English

The brownfield pattern: **native is the host, RN is the guest.** The app boots
into pure native code; only when the user navigates into one specific screen
does an RN surface get mounted into the existing native view hierarchy.

```
                          ┌────────────────────────────┐
                          │   APP PROCESS (one per     │
                          │   platform binary)         │
                          │                            │
                          │   ┌──────────────────┐     │
                          │   │ JS Runtime       │     │
                          │   │ (Hermes + JSI)   │     │
                          │   │                  │     │
                          │   │ TurboModule reg. │     │
                          │   │  AppInfo, Cart   │     │
                          │   └────────▲─────────┘     │
                          │            │ shared        │
                          │            │               │
                          │   ┌────────┴─────────┐     │
                          │   │ ReactHost (And.) │     │
                          │   │ RCTHost   (iOS)  │     │
                          │   └────────▲─────────┘     │
                          │            │ created in    │
                          │            │ MainApp/AppDel│
                          └────────────┼───────────────┘
                                       │
                                       │
                ┌──────────────────────┴──────────────────────┐
                │                                             │
                ▼                                             ▼
   ┌────────────────────────┐                    ┌────────────────────────┐
   │  HomeActivity (kt)     │                    │  HomeViewController    │
   │  HomeViewController(s) │                    │  navigationController  │
   │   • pure native UI     │  ── tap "View ──▶  │   pushes               │
   │   • LAUNCHER           │      Product"      │  ProductDetailVC       │
   └────────────────────────┘                    └───────────┬────────────┘
                                                             │
                                                             ▼
                                            ┌────────────────────────────────┐
                                            │ ProductDetailActivity / VC     │
                                            │   creates ReactSurface or      │
                                            │   RCTRootView, wires init      │
                                            │   props, addSubview(rnView)    │
                                            │                                │
                                            │   ┌────────────────────────┐   │
                                            │   │  React tree mounts:    │   │
                                            │   │  <ProductDetail        │   │
                                            │   │    productId="…"       │   │
                                            │   │    userToken="…" />    │   │
                                            │   │                        │   │
                                            │   │  AppInfo.getAppVersion │   │
                                            │   │  AppInfo.getThemeColor │   │
                                            │   │  Cart.addToCart(…)     │   │
                                            │   └────────────────────────┘   │
                                            └────────────────────────────────┘
```

Three things that follow from this picture:

- **One `ReactHost` / `RCTHost` per process.** Hermes is heavy; building two of
  them duplicates ~100MB of native memory and gives you two disconnected
  module registries. Every RN-hosted screen pulls the host from
  `MainApplication` (Android) or `AppDelegate` (iOS).
- **`ReactRootView` / `RCTRootView` are *cheap surfaces*** into the shared
  runtime. You can have multiple at once. Each one mounts its own React tree
  but they all share the same JS state, the same TurboModule registry.
- **The string passed to `startReactApplication("X", …)` /
  `view(withModuleName: "X", …)` MUST match `AppRegistry.registerComponent('X', …)`**
  on the JS side. Mismatch → blank screen. This is the single most common
  brownfield bug; it's also the easiest to defend against (centralize the name
  in a constant).

---

## File-by-file walkthrough

### Android

**`android/app/src/main/java/com/brownfieldpoc/MainApplication.kt`**
The `Application` subclass that owns the shared `ReactHost`. The
`reactHost` property is a `lazy val` — Hermes / the bundle / the module
registry don't load until *something* asks for it. We add our `AppPackage`
to the autolinked package list (don't replace the autolinked list — RN
core ships required packages through it). Lazy + singleton is the only
correct shape here; anything else either blows up startup time or
duplicates the runtime.

**`android/app/src/main/java/com/brownfieldpoc/HomeActivity.kt`**
Pure-native `AppCompatActivity`. Programmatic UI via `LinearLayout` +
`TextView` + `Button` to keep the file self-contained. Demonstrates that
brownfield costs zero RN startup at app launch — the JS runtime stays cold
until the user navigates *into* a screen that hosts a surface.

**`android/app/src/main/java/com/brownfieldpoc/ProductDetailActivity.kt`**
The brownfield seam. Pulls the singleton `ReactHost` from
`MainApplication`, creates a `ReactSurface` via
`reactHost.createSurface(this, "ProductDetail", initialProps)`, calls
`start()`, sets `surface.view` as the content view. Implements
`DefaultHardwareBackBtnHandler` and forwards lifecycle / back-press events
to the host. The `createSurface` call replaces the deprecated
`ReactRootView.startReactApplication(reactInstanceManager, …)` API — the
old form is the bridged / Old-Arch path, this is bridgeless / New Arch.

**`android/app/src/main/java/com/brownfieldpoc/AppInfoModule.kt`**
TurboModule implementation. Extends `NativeAppInfoSpec` (codegen-generated
abstract class in package `com.brownfieldpoc.spec`). Annotated with
`@ReactModule(name = "AppInfo")`; that string must equal the
`TurboModuleRegistry.getEnforcing<Spec>('AppInfo')` argument in JS.
Implements one async (`getAppVersion(promise)`) and one sync
(`getThemeColor(): String`) method. The sync method is the headline
TurboModule capability — Old-Arch NativeModules couldn't do this.

**`android/app/src/main/java/com/brownfieldpoc/CartModule.kt`**
Second TurboModule. `addToCart(productId)` is fire-and-forget: logs to
Logcat, then posts a `Toast` to the main looper via
`Handler(Looper.getMainLooper()).post { … }`. We avoid
`currentActivity?.runOnUiThread { … }` because `currentActivity` is
nullable mid-rotation.

**`android/app/src/main/java/com/brownfieldpoc/NavModule.kt`**
Third TurboModule. `dismiss()` calls `currentActivity?.finish()` on the UI
thread. The Activity reference comes from `reactApplicationContext.currentActivity`,
which `ReactHost` keeps current via the `onHostResume(activity, …)` forwarding
we wired in `ProductDetailActivity`. This is the "RN asks, native does"
pattern for navigation: JS never manipulates the back-stack itself; it
calls `Nav.dismiss()` and the native side decides what "dismiss" means in
its current navigation context.

**`android/app/src/main/java/com/brownfieldpoc/AppPackage.kt`**
A `BaseReactPackage` (modern replacement for the deprecated
`TurboReactPackage`). Two responsibilities: `getModule(name, ctx)` is the
factory; `getReactModuleInfoProvider()` returns the metadata
(`ReactModuleInfo` per module — name, class, `isTurboModule = true`,
etc.) the runtime uses to register modules without instantiating them
eagerly. Lazy instantiation matters in brownfield: we don't pay
construction cost for unused modules.

**`android/app/src/main/AndroidManifest.xml`**
`HomeActivity` is the LAUNCHER (`MAIN` + `LAUNCHER` intent filter).
`ProductDetailActivity` is declared with `configChanges` covering
keyboard / orientation / screenSize / etc. — without these, Android
destroys + recreates the Activity on rotation, which would unmount the
React tree (visible flicker, lost local state). `windowSoftInputMode=adjustResize`
lets the keyboard reflow the layout.

### iOS

**`ios/BrownfieldPOC/AppDelegate.swift`**
Constructs `RCTReactNativeFactory` (the Bridgeless host wrapper), then
**deliberately replaces** the greenfield convenience
`factory.startReactNative(withModuleName:in:)` with a
`UINavigationController` rooted at `HomeViewController`. The factory is
exposed as a public `var` so secondary screens (`ProductDetailViewController`)
can reach it. `ReactNativeDelegate.bundleURL()` returns the Metro URL in
DEBUG, the baked-in `main.jsbundle` in RELEASE.

**`ios/BrownfieldPOC/HomeViewController.swift`**
Pure-native `UIViewController` with programmatic Auto Layout. On button
tap, instantiates and pushes a `ProductDetailViewController` with
hardcoded `productId` and `userToken`. The native nav stack owns the
back arrow.

**`ios/BrownfieldPOC/ProductDetailViewController.swift`**
The iOS brownfield seam. Pulls the shared `RCTReactNativeFactory` off the
`AppDelegate`, calls
`factory.rootViewFactory.view(withModuleName: "ProductDetail",
 initialProperties: ["productId": …, "userToken": …], launchOptions: nil)`,
adds the returned view to the VC's view hierarchy with safe-area-aware
constraints. No explicit lifecycle wiring — `RCTRootView` (under the
factory's hood) listens to `UIApplicationDidBecomeActive` /
`WillResignActive` itself.

**`ios/BrownfieldPOC/AppInfoModule.swift` + `AppInfoModule.m`**
Swift class with `@objc(AppInfoModule)`. Methods exposed via `@objc`.
The `.m` file uses `RCT_EXTERN_REMAP_MODULE(AppInfo, AppInfoModule, NSObject)`:
the first argument is the JS-facing name, the second is the actual ObjC
class symbol (the Swift class's `@objc` alias). The synchronous
`getThemeColor` is declared with
`RCT_EXTERN__BLOCKING_SYNCHRONOUS_METHOD` (yes, double underscore — Meta's
quirk).

**`ios/BrownfieldPOC/CartModule.swift` + `CartModule.m`**
Same Swift+ObjC pattern. `addToCart(_ productId: NSString)` hops to
`DispatchQueue.main` before presenting `UIAlertController` — UIKit
presentation must run on the main thread, and TurboModule methods can
arrive on the JS thread. Walks up from the key window's
`rootViewController` via `presentedViewController` chasing to find the
topmost VC for presentation.

**`ios/BrownfieldPOC/NavModule.swift` + `NavModule.m`**
Third TurboModule. `dismiss()` walks the rootVC: if a modal is presented
on top, dismiss the modal; otherwise if the rootVC is a
`UINavigationController`, pop its top VC. Decoupled from
`ProductDetailViewController` — the RN screen could be presented modally
or pushed onto a deeper nav stack and the same module would still do the
right thing.

### React / TypeScript

**`src/specs/NativeAppInfo.ts`, `NativeCart.ts`**
TurboModule TS specs. The source of truth. Codegen reads these and emits:
- Android: `NativeAppInfoSpec.kt` / `NativeCartSpec.kt` abstract classes in
  the package set by `package.json:codegenConfig.android.javaPackageName`.
- iOS: ObjC++ protocols and JSI glue under
  `ios/build/generated/ios/ReactCodegen/BrownfieldPOCSpec/`.

A spec's `Spec extends TurboModule` declaration is what lets RN dispatch
the call through JSI directly — no JSON serialization, no async-only
constraint. `TurboModuleRegistry.getEnforcing<Spec>('Name')` throws at JS
load if no native module of that name is registered (Old Arch silently
returned undefined).

**`src/native/AppInfo.ts`, `Cart.ts`**
Thin re-exports of the spec defaults — the consumer-facing module path.
Keeps `src/specs/` as the immutable contract and `src/native/` as the
clean import surface.

**`src/screens/ProductDetail.tsx`**
The RN guest. Reads `productId` and `userToken` from props (Bundle /
NSDictionary keys map 1:1 to component props at mount). Calls
`AppInfo.getThemeColor()` synchronously during initial state setup
(possible because TurboModule sync calls return a value directly through
JSI). Calls `AppInfo.getAppVersion()` asynchronously in `useEffect`,
guarded against state-set-after-unmount via a `cancelled` flag — the host
Activity / VC can tear down the surface at any time. No JS-driven
"Go Back" button: native owns navigation in brownfield, mixing the two is
where most brownfield bugs come from.

**`index.js`**
Two `AppRegistry.registerComponent` calls: the original `BrownfieldPOC`
(kept registered defensively, never used because native is the launcher)
and `'ProductDetail'`. The string `'ProductDetail'` is the contract with
both `ReactRootView.startReactApplication(reactHost, "ProductDetail", …)`
on Android and `factory.rootViewFactory.view(withModuleName: "ProductDetail", …)`
on iOS.

---

## The 7 brownfield mechanics — interview talking points

These are written so you can say them aloud, almost verbatim.

### a. Hosting RN inside a native screen

> "Each RN-hosted native screen creates its own *surface* into the shared JS
> runtime. On Android I call `reactHost.createSurface(activity, moduleName,
> initialProps)` which gives me a `ReactSurface`; its `.view` is a `ReactRootView`
> I drop into the Activity's view hierarchy. On iOS I call
> `factory.rootViewFactory.view(withModuleName:initialProperties:)`, which
> returns a UIView wrapping an `RCTRootView`, and I add it as a subview of my
> ViewController's `view`. The surface concept is the New-Arch generalization
> of what you used to do directly with `ReactRootView.startReactApplication`
> in Old Arch. The view is cheap — its lifetime is the host screen's. The
> *runtime* (Hermes, JSI, module registry) is the expensive thing, and it
> lives at the process level."

### b. Sharing the JS runtime across screens

> "Exactly one `ReactHost` on Android and one `RCTHost` on iOS per process.
> On Android I expose it as a `lazy val` on `MainApplication`; every Activity
> that hosts an RN surface pulls it from there. On iOS I hold the
> `RCTReactNativeFactory` on the `AppDelegate` and read it via
> `UIApplication.shared.delegate as! AppDelegate`. If I built a second one
> per screen, I'd waste ~100MB of native memory, double the bundle parse
> time, and split my module registry — `Cart.addToCart` from screen A would
> dispatch to a different instance than from screen B, breaking any in-memory
> state that module holds. So it's a hard rule: one host, share it."

### c. Passing initial data from native to RN

> "Initial props are how native hands data to the JS guest at mount. On
> Android I marshal Intent extras into a `Bundle`, then pass that Bundle as
> the third argument to `createSurface`. On iOS I build an `NSDictionary`
> and pass it as `initialProperties:`. Both mechanisms map their keys
> directly to the React component's props, so my TS prop type
> `{ productId: string; userToken: string }` has to match the keys I wrote on
> the native side. The constraint is that the values must be serializable to
> JSON-compatible types — strings, numbers, booleans, arrays, dictionaries —
> never custom class instances. For anything richer than initial state I'd
> use a TurboModule call, not props."

### d. Calling native code from RN (TurboModules)

> "I write a TS interface that extends `TurboModule` — that's the source of
> truth. Codegen reads it during the build and produces an abstract Kotlin
> class on Android and an ObjC++ protocol on iOS. I subclass the Kotlin
> abstract directly with `@ReactModule(name = "AppInfo")`. On iOS I write a
> Swift class with `@objc(AppInfoModule)` and a one-line `.m` bridging file
> using `RCT_EXTERN_REMAP_MODULE(AppInfo, AppInfoModule, NSObject)` —
> `_REMAP_` because my Swift class is `AppInfoModule` but the JS-facing name
> is `AppInfo`. The crucial property here is that calls go through JSI
> directly: synchronous methods can return values straight to JS without a
> JSON serialization round-trip, which Old-Arch NativeModules could never do.
> My `getThemeColor` is sync; `getAppVersion` is Promise-based to show both
> shapes."

### e. Triggering native UI from RN

> "`Cart.addToCart(productId)` is a fire-and-forget TurboModule call from JS.
> On Android it logs to Logcat and posts a `Toast` via
> `Handler(Looper.getMainLooper()).post`. On iOS it calls `NSLog` and
> presents a `UIAlertController` after hopping to `DispatchQueue.main.async`.
> Both platforms require the UI work to be on the platform's main thread —
> TurboModule methods are not guaranteed to arrive there, so the explicit
> hop is mandatory. On Android I deliberately use `Looper.getMainLooper`
> instead of `currentActivity?.runOnUiThread` because `currentActivity` is
> nullable during transitions; the application context is always live."

### f. Lifecycle forwarding (and why iOS is simpler)

> "On Android I forward `onPause`, `onResume`, and `onDestroy` from the
> hosting Activity to the `ReactHost` via `onHostPause(this)` /
> `onHostResume(this, this)` / `onHostDestroy(this)`, and I call
> `surface.stop()` in `onDestroy` before `onHostDestroy`. The reason is
> that `ReactHost` keeps an internal reference to the current host activity
> so it can dispatch UI work; without forwarding, the reference outlives the
> Activity and you leak. iOS doesn't need this because `RCTRootView` listens
> to `UIApplicationDidBecomeActive` and `UIApplicationWillResignActive`
> notifications itself — the host VC just has to release the view, which
> happens naturally when the nav controller pops. The trade-off is that
> Android gives you more explicit control (you can pause one surface while
> another stays active); iOS is more opaque but harder to misuse."

### g. Back button forwarding (Android-specific)

> "I implement `DefaultHardwareBackBtnHandler` on the hosting Activity. When
> the user presses Back, my `onBackPressed` calls `reactHost.onBackPressed()`
> — that gives JS the first chance, which is what `BackHandler.addEventListener`
> hooks into for things like dismissing modals. If no JS listener consumes
> the press, RN calls back into me via `invokeDefaultOnBackPressed()`, where
> I call `super.onBackPressed()` to do the standard Activity finish. Skip
> the forwarding and you either kill the Activity directly without giving
> JS a chance, or do nothing at all because RN's listeners are unreachable.
> iOS doesn't need this — there's no hardware back; the nav-bar arrow and
> edge-swipe are handled entirely by `UINavigationController`."

---

## Key concepts cheat-sheet

Cross-translation table for switching between platforms mid-interview:

| Concept | Android | iOS |
|---|---|---|
| App entry point | `MainApplication.kt` | `AppDelegate.swift` |
| Screen primitive | `Activity` (`AppCompatActivity`) | `UIViewController` |
| Shared JS runtime owner | `ReactHost` (lazy val on Application) | `RCTHost` (via `RCTReactNativeFactory` on AppDelegate) |
| Per-screen RN host view | `ReactRootView` (via `ReactSurface`) | `RCTRootView` (via `RCTRootViewFactory`) |
| Mount call | `reactHost.createSurface(ctx, name, props).start()` | `factory.rootViewFactory.view(withModuleName:initialProperties:)` |
| Native module impl | Subclass codegen `NativeXSpec` Kotlin abstract class | Swift `@objc(Class)` + `.m` `RCT_EXTERN_REMAP_MODULE` |
| Native module registration | `BaseReactPackage` in `getPackages()` | Automatic via `RCT_EXTERN_MODULE` macro |
| Manifest / declarations | `AndroidManifest.xml` (Activities, configChanges, intent-filters) | `Info.plist` + AppDelegate code |
| Build system | Gradle + AGP + RN Gradle plugin + CMake | Xcode + CocoaPods + RN script phases |
| Codegen output location | `android/app/build/generated/source/codegen/` | `ios/build/generated/ios/ReactCodegen/` |
| Lifecycle forwarding | **Required** — `onHostPause/Resume/Destroy` | **Automatic** — `RCTRootView` self-subscribes |
| Back button | Manual via `DefaultHardwareBackBtnHandler` | Native nav-bar back; no RN side |
| UI thread hop | `Handler(Looper.getMainLooper()).post { … }` | `DispatchQueue.main.async { … }` |
| Native UI feedback used here | `Toast` | `UIAlertController` |
| Dev bundle URL | `http://10.0.2.2:8081/index.bundle` (emulator alias) | `http://localhost:8081/index.bundle` |
| Release bundle | Asset baked by `:bundleReleaseJsAndAssets` Gradle task | `main.jsbundle` baked by `react-native bundle` Xcode script phase |

---

## Common gotchas (what I learned building this)

1. **Component name mismatch → blank screen.** The string in
   `AppRegistry.registerComponent('ProductDetail', …)` must match exactly
   what `createSurface(…, "ProductDetail", …)` (Android) and
   `view(withModuleName: "ProductDetail", …)` (iOS) pass. Centralize it in
   a constant. **Symptom:** screen mounts but nothing renders, no error.
   **Fix:** grep both sides for the string.

2. **Forgot Android lifecycle forwarding → memory leak.**
   `onPause/onResume/onDestroy` must call `reactHost.onHostPause/Resume/Destroy(this)`,
   and `onDestroy` must call `surface.stop()` before
   `reactHost.onHostDestroy(this)`. **Symptom:** repeated open/close shows
   growing memory in profiler; LeakCanary reports the Activity is retained.
   **Fix:** add the three forwards.

3. **Forgot to re-run `pod install` after changing a TurboModule spec.**
   Codegen runs as a Pod script phase. Editing `src/specs/NativeFoo.ts`
   without re-running `pod install` means iOS still builds against the
   stale generated header. **Symptom:** Swift method doesn't get called from
   JS / "Module not found". **Fix:** `cd ios && bundle exec pod install`.

4. **Manifest `configChanges` missing → screen flicker on rotation.**
   Android's default behavior is to destroy + recreate the Activity on
   any config change, which unmounts the entire React tree. The
   `configChanges` declaration tells Android: "I'll handle these myself,
   don't recreate me." RN listens for the same events and reflows
   internally. **Symptom:** rotate → screen blanks then re-renders → lost
   local component state. **Fix:** add `keyboard|keyboardHidden|orientation|screenSize|screenLayout|uiMode`
   to the Activity's `configChanges`.

5. **iOS native module method on the wrong thread → crash.** UIKit calls
   (UIAlertController, layout, presentation) must run on main. TurboModule
   methods can be invoked from the JS thread or off-main. Wrap any UI work
   in `DispatchQueue.main.async { … }`. **Symptom:** intermittent
   `_NSAssertionFailureMustBeMainThread` crash, more likely on slower
   devices or with the JS thread under load. **Fix:** explicit main hop.

6. **`RCT_EXTERN_MODULE` vs `RCT_EXTERN_REMAP_MODULE` confusion.** If your
   Swift class is named `AppInfoModule` and you write
   `RCT_EXTERN_MODULE(AppInfo, NSObject)`, the linker fails with
   "Undefined symbols: _OBJC_CLASS_$_AppInfo" because the macro expects an
   ObjC class literally named `AppInfo`. Use `RCT_EXTERN_REMAP_MODULE(jsName,
   actualClassName, super)` to keep the suffix on the class name while
   exposing the module under the shorter JS name. **Symptom:** linker
   error at iOS build. **Fix:** REMAP variant.

7. **Adding new files to the Xcode target.** Writing a `.swift` or `.m`
   file to disk is not enough — Xcode only compiles files referenced in
   `project.pbxproj`. Hand-editing pbxproj is error-prone (UUIDs, build
   phases, file refs all need to match). The `xcodeproj` Ruby gem (already
   installed via Bundler) is the safe tool: load the project, find the
   group, `new_reference(absolute_path)`, save. **Symptom:** Swift class
   compiles fine when you build manually but RN's wrapper says
   "Build input files cannot be found". **Fix:** programmatically add the
   files.

8. **Bridge module not registered in `BaseReactPackage` → "module not found"
   in JS.** A common refactor mistake: rename a module class but forget to
   update the `getModule(name, ctx)` switch or the `ReactModuleInfoProvider`
   map. Both must mention every exposed module. **Symptom:** JS throws
   "Module 'X' is not registered" at first call. **Fix:** add the missing
   entries.

---

## What this POC does NOT cover

Honest scope statement — be ready to discuss these in the interview even
though the POC doesn't implement them.

- **Multiple RN screens with React Navigation inside RN.** Our pattern
  pushes one VC / Activity per RN screen, with native owning the nav stack.
  An alternative is a single host that mounts a JS-side React Navigation
  stack — different trade-offs (richer transitions, but back-stack mixing
  with the native stack gets hairy). I'd default to the native-owned nav
  unless the brownfield app is doing significant in-RN deep flows.
- **Bidirectional events via `DeviceEventEmitter` / `RCTEventEmitter`.**
  Our flow is one-way (JS → native via TurboModule calls). For native →
  JS push events you'd subclass `RCTEventEmitter` (iOS) or extend the
  `RCTDeviceEventEmitter` JS module (Android). Useful for things like
  "auth token refreshed" or "background location update".
- **Production hardening.** Code obfuscation (R8 / ProGuard rules for the
  RN runtime), source maps, crash reporting (Crashlytics or Sentry hooked
  into both the JS and native sides), bundle splitting (RAM bundles or
  inline requires for cold-start optimization).
- **Authentication / Keychain / EncryptedSharedPreferences.** For real
  apps the user-token flow we faked here would round-trip through
  platform secure storage. Typically exposed as another TurboModule.
- **Custom Fabric components (native UI in RN).** Fabric is enabled (it
  comes free with New Arch) but we haven't written any custom native view
  components. The codegen story for Fabric components is
  `type: "components"` in `codegenConfig` and a separate spec file format.
- **Bundle hot-update / OTA updates.** EAS Update or Microsoft's
  CodePush. Out of scope; would replace the static `main.jsbundle` with a
  runtime-fetched bundle on cold start.

Mention these proactively if asked "what would you change for production"
— shows you're thinking past the demo.

---

## Talking points for common interview questions

### "Walk me through your POC."

> "Both platforms launch into a pure-native home screen — `HomeActivity` on
> Android, `HomeViewController` on iOS — with zero React Native involvement
> at app start. The RN runtime is constructed lazily on first access. When
> the user taps the View Product button, native pushes a second screen
> (`ProductDetailActivity` / `ProductDetailViewController`). That second
> screen is the brownfield seam: it pulls the singleton `ReactHost` /
> `RCTReactNativeFactory` off the Application / AppDelegate, creates a
> surface for the `ProductDetail` JS component with initial props
> (productId and userToken from the Intent or VC init), and mounts the
> resulting view as a subview. The React component reads its props, calls
> two TurboModules — `AppInfo.getAppVersion` async and
> `AppInfo.getThemeColor` synchronously — and shows an Add to Cart button
> that calls into `Cart.addToCart`, which the native side responds to with
> a Toast on Android or a UIAlertController on iOS."

### "How does data flow between native and RN here?"

> "Three channels. Inbound at mount time: native marshals primitives into a
> Bundle / NSDictionary that becomes the React component's initial props.
> Inbound at any time: TurboModules — JS calls, native returns values
> through JSI (synchronously for cheap reads like getThemeColor,
> asynchronously via Promises for things that can fail like getAppVersion).
> Outbound: JS triggers TurboModule methods that produce native side
> effects — Cart.addToCart logs and shows native UI. There's a fourth
> channel I haven't used here, RCTEventEmitter / DeviceEventEmitter, for
> push-style native → JS events."

### "What's the lifecycle story?"

> "On Android, explicit forwarding. The hosting Activity overrides
> `onPause`, `onResume`, and `onDestroy` and calls
> `reactHost.onHostPause/Resume/Destroy(this)`; `onDestroy` also calls
> `surface.stop()` to unmount the React tree before the Activity goes
> away. Without this, `ReactHost` retains the dead Activity — leak. On
> iOS, automatic. `RCTRootView` subscribes to `UIApplication` lifecycle
> notifications itself, and the view is released when the host VC
> deinits. The trade-off is Android gives more explicit control, iOS is
> harder to misuse but more opaque."

### "Why is iOS simpler than Android in some ways?"

> "Three concrete examples. First, lifecycle: iOS doesn't require explicit
> forwarding because `RCTRootView` listens to `UIApplicationDidBecomeActive`
> notifications itself. Second, the back button: iOS has no hardware back,
> so there's no equivalent of `DefaultHardwareBackBtnHandler` and no
> `onBackPressed → reactHost.onBackPressed → invokeDefaultOnBackPressed`
> dance. Third, navigation primitives: `UINavigationController` is the one
> blessed way to push and pop, vs. Android's `Activity.startActivity` +
> manifest declaration + back-stack management. iOS is harder in other
> ways — adding files to the Xcode project requires touching pbxproj,
> CocoaPods has more moving pieces than Gradle, and Swift↔ObjC bridging
> selectors are a category of bug Android doesn't have."

### "What would you change for production?"

> "Five things. First, secure storage: the user token here is hardcoded; in
> production it would round-trip through Keychain / EncryptedSharedPreferences,
> exposed as another TurboModule. Second, observability: Crashlytics or
> Sentry on both the JS and native sides, with source maps uploaded so JS
> stack traces are readable. Third, code shrinking: ProGuard rules for the
> Android side and bitcode for iOS; some RN classes need explicit keep
> rules. Fourth, bundle optimization: RAM bundles or inline-requires to
> drop cold-start time. Fifth, OTA updates: EAS Update or CodePush so we
> can ship JS-only fixes without an app-store cycle. None of these are
> brownfield-specific — they're standard mobile production hardening — but
> brownfield apps are usually large and care about every one of them."
