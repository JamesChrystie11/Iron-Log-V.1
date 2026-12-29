IRONLOG iPhone PWA package

This is a progressive-web-app version of the IRONLOG tracker. It must be hosted at an HTTPS web address to install as a Home Screen web app and use its offline cache.

Phone-only path (example using GitHub Pages):
1. In Safari on iPhone, sign in/create a GitHub account and create a new public repository named ironlog.
2. Use Add file > Upload files and upload the contents of this folder (index.html, manifest.webmanifest, sw.js, ironlog-icon.svg). Do not upload the outer folder as a nested folder.
3. In repo Settings > Pages, choose deploy from branch, select main and /(root), then Save.
4. Wait for Pages to publish, then open the resulting https://...github.io/ironlog/ URL in Safari.
5. Tap Share > Add to Home Screen > Add. Launch IRONLOG from the new icon.

Data note: The tracker currently stores records locally in browser storage on this device. Export backups regularly. It does not yet have account login/cloud sync or direct Apple Health/Watch access.
