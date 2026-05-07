package com.brownfieldpoc

import android.content.Intent
import android.graphics.Color
import android.os.Bundle
import android.view.Gravity
import android.view.ViewGroup.LayoutParams
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import androidx.appcompat.app.AppCompatActivity

// Pure-native Activity. Zero React Native involvement.
// In a real brownfield app this is your existing pre-RN home screen. The whole point is that
// app launch costs ZERO React Native startup time — Hermes / the bundle don't load until
// the user navigates into a screen that hosts RN.
class HomeActivity : AppCompatActivity() {

  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(savedInstanceState)

    val container = LinearLayout(this).apply {
      orientation = LinearLayout.VERTICAL
      gravity = Gravity.CENTER
      setBackgroundColor(Color.WHITE)
      setPadding(48, 48, 48, 48)
      layoutParams = LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT)
    }

    val title = TextView(this).apply {
      text = "Native Home Screen (Kotlin)"
      textSize = 22f
      setTextColor(Color.BLACK)
      gravity = Gravity.CENTER
      setPadding(0, 0, 0, 24)
    }

    val subtitle = TextView(this).apply {
      text = "This screen is 100% native. Tap below to push a screen that hosts a React Native surface."
      textSize = 14f
      setTextColor(Color.DKGRAY)
      gravity = Gravity.CENTER
      setPadding(16, 0, 16, 48)
    }

    val openButton = Button(this).apply {
      text = "View Product (Opens RN)"
      setOnClickListener {
        // Pass primitive data through the Intent. These extras become the RN component's
        // initialProperties (after we marshal them into a Bundle inside ProductDetailActivity).
        // Hardcoded here so the demo is reproducible — in a real app these come from your
        // domain layer (a product list, a deep link payload, an auth session, etc.).
        val intent = Intent(this@HomeActivity, ProductDetailActivity::class.java).apply {
          putExtra("productId", "SKU-12345")
          putExtra("userToken", "abc-123-token")
        }
        startActivity(intent)
      }
    }

    container.addView(title)
    container.addView(subtitle)
    container.addView(openButton)
    setContentView(container)
  }
}
