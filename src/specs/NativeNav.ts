import type { TurboModule } from 'react-native';
import { TurboModuleRegistry } from 'react-native';

// 3rd TurboModule. Same shape as Cart — fire-and-forget, no return value, no Promise.
//
// WHY THIS IS A NATIVE MODULE INSTEAD OF JS-SIDE NAVIGATION:
// In brownfield, the NATIVE SIDE OWNS THE NAVIGATION STACK (Activity back-stack on Android,
// UINavigationController on iOS). If JS tried to dismiss the screen by manipulating its own
// component state — e.g., conditional rendering, a JS router — the underlying native stack
// would still think the screen is mounted. You'd see ghost back buttons, the swipe gesture
// would still pop the dead screen, and the host VC/Activity would leak until the user popped
// it manually. The defensible pattern is: JS REQUESTS dismissal via a bridge call, native
// performs the actual pop.
export interface Spec extends TurboModule {
  dismiss(): void;
}

export default TurboModuleRegistry.getEnforcing<Spec>('Nav');
