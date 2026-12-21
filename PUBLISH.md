# Publish the repository

This archive is ready to unpack into a new repository; it has not been uploaded to GitHub.

1. Extract the archive and enter the `dv-verification-toolkit` directory.
2. Review the source and license. The copyright holder is set to the requested GitHub username `prem476`; update it if a different holder is appropriate.
3. Create an empty public repository named `dv-verification-toolkit` at https://github.com/new. Do not initialize a second README or license.
4. From the extracted directory:

```sh
git init
git add .
git commit -m "Initial DV verification toolkit"
git branch -M main
git remote add origin https://github.com/prem476/dv-verification-toolkit.git
git push -u origin main
```

Authenticate through GitHub's normal secure sign-in or credential manager. Do not paste tokens in source or public issues. Alternatively upload the extracted files through GitHub's web UI; ensure hidden `.github` and `.gitignore` files are included.

Open the Actions tab and inspect the actual job results. Fix any build problems using a new commit. Run the UVM tests when a suitable simulator is available. Maintain the repo and document genuine contributions and adoption. Having a repository alone does not guarantee acceptance into any open-source support program.
