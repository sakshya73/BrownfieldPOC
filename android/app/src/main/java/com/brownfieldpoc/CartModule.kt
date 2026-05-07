package com.brownfieldpoc

import android.os.Handler
import android.os.Looper
import android.util.Log
import android.widget.Toast
import com.brownfieldpoc.spec.NativeCartSpec
import com.facebook.react.bridge.ReactApplicationContext
import com.facebook.react.module.annotations.ReactModule

@ReactModule(name = CartModule.NAME)
class CartModule(reactContext: ReactApplicationContext) : NativeCartSpec(reactContext) {

  override fun getName(): String = NAME

  override fun addToCart(productId: String) {
    // 1) Logcat — survives across navigations, useful for the interviewer to verify a real call happened.
    Log.i(TAG, "addToCart called from JS with productId=$productId")

    // 2) Native UI feedback — the whole point of "calling native from RN".
    // Toast must run on the main (UI) thread. We post to Looper.getMainLooper() instead of
    // using currentActivity?.runOnUiThread because currentActivity is nullable (could be null
    // during rotation or between activity transitions). The application context is always live.
    Handler(Looper.getMainLooper()).post {
      Toast.makeText(
        reactApplicationContext,        // application context — Toast does NOT need an Activity
        "Added $productId to cart",
        Toast.LENGTH_SHORT,
      ).show()
    }
  }

  companion object {
    const val NAME = "Cart"
    private const val TAG = "CartModule"
  }
}
