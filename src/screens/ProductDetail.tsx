import React, { useEffect, useState } from 'react';
import {
  Pressable,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import AppInfo from '../native/AppInfo';
import Cart from '../native/Cart';
import Nav from '../native/Nav';

// Props shape MUST match the Bundle (Android) / NSDictionary (iOS) keys passed by native.
// Native calls startReactApplication(..., bundleWith {productId, userToken}) — those keys
// arrive here as the component's initial props.
type Props = {
  productId: string;
  userToken: string;
};

export default function ProductDetail({ productId, userToken }: Props) {
  const [appVersion, setAppVersion] = useState<string>('loading...');
  // getThemeColor is SYNC — we can call it during render-time initialization.
  // Old-arch NativeModules couldn't do this; everything had to be Promise-wrapped.
  const [themeColor] = useState<string>(() => AppInfo.getThemeColor());

  useEffect(() => {
    let cancelled = false;
    AppInfo.getAppVersion()
      .then(v => { if (!cancelled) setAppVersion(v); })
      .catch(e => { if (!cancelled) setAppVersion(`error: ${e.message}`); });
    return () => {
      // Guard against state updates after unmount (e.g. user pressed back before promise resolved).
      // In a brownfield app the host can tear down the surface at any time.
      cancelled = true;
    };
  }, []);

  // Show enough to confirm the token round-tripped, but don't print an entire auth credential.
  const truncatedToken = userToken.length > 12
    ? `${userToken.slice(0, 12)}…`
    : userToken;

  return (
    <View style={styles.container}>
      <Text style={styles.title}>RN Product Detail</Text>
      <Text style={styles.subtitle}>This screen is React Native, hosted by a native Activity / ViewController.</Text>

      <Field label="Product ID (from native)" value={productId} />
      <Field label="User Token (from native)" value={truncatedToken} />
      <Field label="App Version (TurboModule, async)" value={appVersion} />

      <View style={styles.row}>
        <Text style={styles.label}>Theme Color (TurboModule, sync)</Text>
        <View style={styles.valueRow}>
          <Text style={styles.value}>{themeColor}</Text>
          <View style={[styles.swatch, { backgroundColor: themeColor }]} />
        </View>
      </View>

      <Pressable
        style={({ pressed }) => [styles.button, pressed && styles.buttonPressed]}
        onPress={() => Cart.addToCart(productId)}>
        <Text style={styles.buttonText}>Add to Cart (calls native)</Text>
      </Pressable>

      {/* Nav.dismiss is the brownfield way to navigate from JS:
          we ASK native (via a TurboModule) to pop the screen, instead of trying to
          manipulate navigation from the JS side. Native then calls Activity.finish() (Android)
          or popViewController (iOS). This keeps the native nav stack as the single source
          of truth. */}
      <Pressable
        style={({ pressed }) => [styles.button, styles.secondary, pressed && styles.buttonPressed]}
        onPress={() => Nav.dismiss()}>
        <Text style={styles.buttonText}>Continue Shopping (asks native to pop)</Text>
      </Pressable>

      <Text style={styles.hint}>
        Device Back (Android) and nav-bar back (iOS) also work — same outcome,
        different invocation path.
      </Text>
    </View>
  );
}

function Field({ label, value }: { label: string; value: string }) {
  return (
    <View style={styles.row}>
      <Text style={styles.label}>{label}</Text>
      <Text style={styles.value}>{value}</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, padding: 24, backgroundColor: '#FFFFFF' },
  title: { fontSize: 22, fontWeight: '600', marginBottom: 4, color: '#111' },
  subtitle: { fontSize: 13, color: '#555', marginBottom: 24 },
  row: { marginBottom: 14 },
  label: { fontSize: 12, color: '#666', marginBottom: 2 },
  value: { fontSize: 16, color: '#111', fontFamily: 'Menlo' },
  valueRow: { flexDirection: 'row', alignItems: 'center' },
  swatch: { width: 18, height: 18, borderRadius: 4, marginLeft: 10, borderWidth: 1, borderColor: '#0002' },
  button: {
    backgroundColor: '#3F51B5',
    paddingVertical: 14,
    borderRadius: 6,
    alignItems: 'center',
    marginTop: 20,
  },
  buttonPressed: { opacity: 0.7 },
  secondary: { backgroundColor: '#666', marginTop: 10 },
  buttonText: { color: '#FFF', fontSize: 16, fontWeight: '600' },
  hint: { fontSize: 12, color: '#888', marginTop: 16, textAlign: 'center' },
});
