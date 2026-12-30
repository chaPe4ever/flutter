## 1.1.0

#### What's new:

* `kInterstitialAdExpiry` (1 hour, AdMob's lifetime of a loaded ad). A preloaded interstitial at least this old is disposed and a fresh one is loaded instead of showing it. The age is read from `adsClockPod` (`AdsClock`), which tests override.

#### Fixes:

* The interstitial preloaded while an ad is on screen is kept for the next `showInterstitialAd`, which shows it without a new load; before, dismissing the current ad dropped it without disposing it. Every ad is disposed exactly once, including a preload that finishes after the pod is disposed, and a show that takes over an in-flight preload owns that ad.
* Ads are personalised when the UMP consent status is `obtained` or `notRequired`; only `required` and `unknown` request non-personalised ads. Before, every user outside the EEA got non-personalised ads.
* `showInterstitialAd` calls `onAdFailedToShowFullScreenContent` with `AdsInitException` before ads are initialised (it still throws) and with `AdsConsentChoicesOptedOutException` when consent blocks ad requests, so callers can release the slot and log the failure. A failing `testDeviceIds` update no longer throws out of `showInterstitialAd`: it calls `onAdFailedToShowFullScreenContent` with `AdsLoadException` and leaves the pod in an error state.
* A failure to show a loaded interstitial is always `AdsShowException`, with the platform code in `innerCode`. Before, show errors went through the load-error codes, so Android "ad reused" (1) read as no fill, "not ready" (2) as an ad blocker and "app not in foreground" (3) as a consent opt-out.
* Load errors map per platform: no fill is code 3 on Android and 1 on iOS, plus mediation no fill (9) on both; code 2 stays `AdsBlockerException`; every other code, such as Android invalid request (1) or iOS server error (3), is `AdsLoadException` with the code in `innerCode`. Before, Android invalid request read as no fill and iOS server errors as a consent opt-out.

## 1.0.0

#### What's new:

* First version