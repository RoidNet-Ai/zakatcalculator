package com.roidnet.zakatcalculator

import android.content.Context
import android.view.LayoutInflater
import android.view.View
import android.widget.Button
import android.widget.ImageView
import android.widget.TextView
import com.google.android.gms.ads.nativead.MediaView
import com.google.android.gms.ads.nativead.NativeAd
import com.google.android.gms.ads.nativead.NativeAdView
import io.flutter.plugins.googlemobileads.NativeAdFactory

/**
 * Our own native ad factory. The main image/video asset is rendered in a
 * [MediaView] bound via [NativeAdView.setMediaView] and its mediaContent,
 * as the AdMob validator requires; the icon is the only ImageView.
 */
class ZakatNativeAdFactory(private val context: Context) : NativeAdFactory {
    override fun createNativeAd(
        nativeAd: NativeAd,
        customOptions: MutableMap<String, Any>?,
    ): NativeAdView {
        val adView = LayoutInflater.from(context)
            .inflate(R.layout.native_ad_layout, null) as NativeAdView

        val headline = adView.findViewById<TextView>(R.id.ad_headline)
        headline.text = nativeAd.headline
        adView.headlineView = headline

        val body = adView.findViewById<TextView>(R.id.ad_body)
        if (nativeAd.body.isNullOrEmpty()) {
            body.visibility = View.GONE
        } else {
            body.text = nativeAd.body
            body.visibility = View.VISIBLE
        }
        adView.bodyView = body

        val mediaView = adView.findViewById<MediaView>(R.id.ad_media)
        mediaView.mediaContent = nativeAd.mediaContent
        adView.setMediaView(mediaView)

        val icon = adView.findViewById<ImageView>(R.id.ad_icon)
        val iconImage = nativeAd.icon
        if (iconImage == null) {
            icon.visibility = View.GONE
        } else {
            icon.setImageDrawable(iconImage.drawable)
            icon.visibility = View.VISIBLE
        }
        adView.iconView = icon

        val advertiser = adView.findViewById<TextView>(R.id.ad_advertiser)
        if (nativeAd.advertiser.isNullOrEmpty()) {
            advertiser.visibility = View.GONE
        } else {
            advertiser.text = nativeAd.advertiser
            advertiser.visibility = View.VISIBLE
        }
        adView.advertiserView = advertiser

        val cta = adView.findViewById<Button>(R.id.ad_cta)
        if (nativeAd.callToAction.isNullOrEmpty()) {
            cta.visibility = View.GONE
        } else {
            cta.text = nativeAd.callToAction
            cta.visibility = View.VISIBLE
        }
        adView.callToActionView = cta

        adView.setNativeAd(nativeAd)
        return adView
    }
}
