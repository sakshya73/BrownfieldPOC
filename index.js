/**
 * @format
 */

import { AppRegistry } from 'react-native';
import App from './App';
import ProductDetail from './src/screens/ProductDetail';
import { name as appName } from './app.json';

// We register two components on JS startup:
//
// 1. The original 'BrownfieldPOC' app component — kept registered so a misconfigured native build
//    that still tries to mount it doesn't crash. Not actually used: HomeActivity / HomeViewController
//    are the launchers and they never call startReactApplication("BrownfieldPOC", ...).
//
// 2. 'ProductDetail' — the brownfield-hosted screen. Native passes this exact string to
//    ReactRootView.startReactApplication / RCTRootViewFactory's withModuleName. NAME MUST MATCH.
AppRegistry.registerComponent(appName, () => App);
AppRegistry.registerComponent('ProductDetail', () => ProductDetail);
