# Web preview

The iPhone app's screens rebuilt for the browser: https://michael-olivier.github.io/sandbagger-ios/

It is a copy, not the Swift app running in a browser, so **changes to the app must be repeated here**. Computers see it inside an iPhone frame. Phones see it full screen.

| File | What it holds |
|---|---|
| `golf.js` | Sample data, scoring and saving (copy of `Models`, `Scoring` and `Data`) |
| `app.js` | Screens |
| `styles.css` | Looks, iPhone frame and phone layout |
| `assets.sh` | Remakes `assets/` from the app's images and font |

Run it: `python3 -m http.server 4173 --directory web`, then open http://localhost:4173.

Test it: `node --test web/tests/golf.test.mjs`. The expected results come from the real Swift code. After changing scoring or sample data in the app, run `sh web/tests/export.sh` on a Mac first.

Pushing changes in `web/` to `main` tests and publishes it. Casual rounds are left out. Scores and sign ups stay in the visitor's browser.
