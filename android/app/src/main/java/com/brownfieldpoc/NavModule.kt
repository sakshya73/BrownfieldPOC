package com.brownfieldpoc

import android.os.Handler
import android.os.Looper
import com.brownfieldpoc.spec.NativeNavSpec
import com.facebook.react.bridge.ReactApplicationContext
import com.facebook.react.module.annotations.ReactModule

@ReactModule(name = NavModule.NAME)
class NavModule(reactContext: ReactApplicationContext) : NativeNavSpec(reactContext) {

  override fun getName(): String = NAME

  override fun dismiss() {
    // Activity.finish() is the standard way to pop yourself off the back-stack —
    // equivalent to the user pressing the system Back button when this Activity is on top.
    //
    // We pull `currentActivity` from ReactApplicationContext rather than holding our own
    // reference: ReactHost tracks the foreground activity via onHostResume(activity, ...)
    // forwarding (which we do in ProductDetailActivity). So when JS calls Nav.dismiss()
    // while the user is on ProductDetailActivity, currentActivity IS that activity.
    //
    // currentActivity can be null in edge cases (mid-rotation, transition between activities,
    // or if the host process is in the background). Treat that as a no-op rather than
    // crashing — there's nothing to dismiss when the screen isn't on top anyway.
    val activity = reactApplicationContext.currentActivity ?: return

    // finish() must run on the UI thread. Hop explicitly because TurboModule methods can
    // arrive off-main. (We use Looper.getMainLooper instead of activity.runOnUiThread to
    // stay consistent with the pattern from CartModule.)
    Handler(Looper.getMainLooper()).post {
      activity.finish()
    }
  }

  companion object {
    const val NAME = "Nav"
  }
}
