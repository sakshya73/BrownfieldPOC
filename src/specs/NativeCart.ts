import type { TurboModule } from 'react-native';
import { TurboModuleRegistry } from 'react-native';

export interface Spec extends TurboModule {
  // Fire-and-forget native action. Native impl logs and shows native UI feedback
  // (Toast on Android, UIAlertController on iOS). Sync void = JS thread proceeds immediately
  // once the call is dispatched; native does its UI work on its own UI thread.
  addToCart(productId: string): void;
}

export default TurboModuleRegistry.getEnforcing<Spec>('Cart');
