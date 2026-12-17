package com.janithlakshsiri.neurofit

import android.app.Activity
import android.os.Bundle
import android.view.Gravity
import android.view.ViewGroup
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView

/** A small system-launched disclosure page; health reads remain in Flutter's health plugin. */
class HealthPermissionsRationaleActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val content = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(48, 48, 48, 32)
        }
        content.addView(TextView(this).apply {
            text = "How NeuroFit uses Health Connect"
            textSize = 22f
        })
        content.addView(TextView(this).apply {
            text = "NeuroFit can read heart rate variability (HRV), heart rate, " +
                "resting heart rate, sleep duration and stages, respiratory rate, " +
                "and active calories to calculate recovery and workout readiness. " +
                "Each signal is optional. If permission is missing or no reading " +
                "is available, NeuroFit leaves that value unavailable rather than " +
                "substituting a made-up measurement. Health data is used for " +
                "readiness features; saved readiness results may sync to your " +
                "NeuroFit account when you are signed in. You can revoke access " +
                "or withdraw consent in NeuroFit settings at any time."
            textSize = 16f
            setPadding(0, 24, 0, 24)
        })
        content.addView(Button(this).apply {
            text = "Close"
            setOnClickListener { finish() }
        })

        setContentView(ScrollView(this).apply {
            addView(content, ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            ))
        })
        window?.setGravity(Gravity.CENTER)
    }
}
