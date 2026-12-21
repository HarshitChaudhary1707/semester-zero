# Publishing Semester Zero

## Browser and Android

The browser export is in `play/`. In the repository's Pages settings choose **GitHub Actions** as the publishing source. The **Publish browser game** workflow deploys that folder on changes to the browser build and supports manual runs. Check that the title loads, enter Explore City and open the mission map after a deployment.

The Android build is the arm64 debug APK in the repository. Its signing keys stay with the maintainer.

## Optional payments on itch.io

Create an HTML project with the title **Semester Zero**. For the browser upload, zip the contents of `play/` so that `index.html` is at the archive root. Mark that ZIP as playable in the browser. Upload the Android APK as a separate downloadable file.

Choose **$0 or Donate** for pricing, optionally suggest $2, and connect your own payout method in creator settings. Include a link back to the source repository for contributors. Use a verified public game URL when linking to the donation page from GitHub. [itch.io pricing](https://itch.io/docs/creators/pricing)
