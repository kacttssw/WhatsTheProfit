# Contributing to WhatsTheProfit

Keep all code, comments, UI and documentation in English. Discuss scope
and version changes with the maintainer before implementing them.

1. Check Git status and preserve unrelated work. Keep WhatsThisFor independent.
2. Edit the production addon under WhatsTheProfit/. Change experimental
   probes only under diagnostics/. Never load probe code from the product.
3. Add regression cases to tests/economy.lua when changing calculation rules.
   Document assumptions and any changes to input or result semantics.
4. Run the [offline checks](docs/testing.md) and review the TOC load order.
   Record client build, locale and addon versions for in-game checks.
   Remove personal data from bug reports and screenshots.

## Distribution

Run `python tools/package_release.py` after the offline tests. The versioned
folder under `dist/` contains both archives and their SHA-256 hashes.
Prepare a runtime ZIP with WhatsTheProfit/WhatsTheProfit.toc
and only its dependencies and required notices. Verify each entry and archive
integrity. Match the TOC, changelog, tag and English release notes. Use the
runtime ZIP for CurseForge and include the matching source ZIP and SHA256SUMS.txt
on GitHub. Validate a clean installation before publishing. The diagnostic
ZIP must never be used for a release.
