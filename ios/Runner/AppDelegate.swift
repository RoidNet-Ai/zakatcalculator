import Flutter
import GoogleMobileAds
import UIKit
import google_mobile_ads

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // Own native factory (MediaView for the main asset), id must match
    // NativeAdCard.factoryId in Dart.
    FLTGoogleMobileAdsPlugin.registerNativeAdFactory(
      engineBridge.pluginRegistry,
      factoryId: "zakatNativeAd",
      nativeAdFactory: ZakatNativeAdFactory())
  }
}

/// Our own native ad factory. The main image/video asset is rendered in a
/// `MediaView` inside a `NativeAdView`, as the AdMob validator requires;
/// the icon is the only image view. The "Ad" label is drawn by Flutter
/// above this view; AdChoices is added by the SDK.
class ZakatNativeAdFactory: NSObject, FLTNativeAdFactory {
  func createNativeAd(
    _ nativeAd: NativeAd, customOptions: [AnyHashable: Any]? = nil
  ) -> NativeAdView? {
    let adView = NativeAdView()
    adView.translatesAutoresizingMaskIntoConstraints = false

    let headline = UILabel()
    headline.font = .boldSystemFont(ofSize: 16)
    headline.numberOfLines = 2
    headline.text = nativeAd.headline
    adView.headlineView = headline

    let body = UILabel()
    body.font = .systemFont(ofSize: 14)
    body.numberOfLines = 2
    body.text = nativeAd.body
    body.isHidden = (nativeAd.body ?? "").isEmpty
    adView.bodyView = body

    let mediaView = MediaView()
    mediaView.mediaContent = nativeAd.mediaContent
    adView.mediaView = mediaView

    let icon = UIImageView()
    icon.contentMode = .scaleAspectFit
    icon.image = nativeAd.icon?.image
    icon.isHidden = nativeAd.icon == nil
    adView.iconView = icon

    let advertiser = UILabel()
    advertiser.font = .systemFont(ofSize: 13)
    advertiser.numberOfLines = 1
    advertiser.text = nativeAd.advertiser
    advertiser.isHidden = (nativeAd.advertiser ?? "").isEmpty
    adView.advertiserView = advertiser

    let cta = UIButton(type: .system)
    cta.setTitle(nativeAd.callToAction, for: .normal)
    cta.titleLabel?.font = .boldSystemFont(ofSize: 15)
    cta.isHidden = (nativeAd.callToAction ?? "").isEmpty
    // The SDK handles the tap through the NativeAdView; the button itself
    // must not swallow it as a plain control.
    cta.isUserInteractionEnabled = false
    adView.callToActionView = cta

    let bottomRow = UIStackView(arrangedSubviews: [icon, advertiser, cta])
    bottomRow.axis = .horizontal
    bottomRow.alignment = .center
    bottomRow.spacing = 8
    icon.widthAnchor.constraint(equalToConstant: 40).isActive = true
    icon.heightAnchor.constraint(equalToConstant: 40).isActive = true

    let stack = UIStackView(arrangedSubviews: [headline, body, mediaView, bottomRow])
    stack.axis = .vertical
    stack.spacing = 8
    stack.translatesAutoresizingMaskIntoConstraints = false
    adView.addSubview(stack)
    NSLayoutConstraint.activate([
      stack.topAnchor.constraint(equalTo: adView.topAnchor, constant: 4),
      stack.leadingAnchor.constraint(equalTo: adView.leadingAnchor, constant: 4),
      stack.trailingAnchor.constraint(equalTo: adView.trailingAnchor, constant: -4),
      stack.bottomAnchor.constraint(equalTo: adView.bottomAnchor, constant: -4),
      mediaView.heightAnchor.constraint(greaterThanOrEqualToConstant: 140),
    ])

    adView.nativeAd = nativeAd
    return adView
  }
}
