// Thin re-export so callers do `import AppInfo from '../native/AppInfo'` instead of reaching
// into the spec file. Keeps spec/impl boundary visible: src/specs is the contract, src/native
// is the consumer-facing API.
export { default } from '../specs/NativeAppInfo';
