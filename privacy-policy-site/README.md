# Home Maintenance Log — Privacy Policy

Standalone static website for the public Privacy Policy.

**Repository:** `git@github.com:Rehan-muslim-brainx/privacy_policy_home_app.git`

This site is not part of the Flutter app. It contains only static HTML/CSS/JS.

## Folder structure

```text
.
├── index.html      # Privacy Policy page (main entry)
├── styles.css      # Responsive styles
├── script.js       # Footer year only (no tracking)
├── vercel.json     # Static deploy hints for Vercel
├── .gitignore
└── README.md
```

## Local preview

```bash
open index.html
# or
python3 -m http.server 8080
```

## Push to GitHub

From this directory (as the repository root):

```bash
git init
git add .
git commit -m "Add Home Maintenance Log privacy policy site"
git branch -M main
git remote add origin git@github.com:Rehan-muslim-brainx/privacy_policy_home_app.git
git push -u origin main
```

If the remote already exists and this folder is the working tree:

```bash
git remote add origin git@github.com:Rehan-muslim-brainx/privacy_policy_home_app.git
git add .
git commit -m "Add Home Maintenance Log privacy policy site"
git push -u origin main
```

## Deploy on Vercel

1. Import `Rehan-muslim-brainx/privacy_policy_home_app` in the [Vercel dashboard](https://vercel.com).
2. **Framework Preset:** Other  
3. **Build Command:** leave empty (no build)  
4. **Output Directory:** leave empty / `.`  
5. **Install Command:** leave empty  
6. Deploy.

Or with CLI from this folder:

```bash
npx vercel --prod
```

After deploy, use the HTTPS URL in Google Play Console → App content → Privacy policy.

## Notes

- No backend, login, forms, cookies, analytics, or tracking.
- Contact: support@homemaintenancelog.app
