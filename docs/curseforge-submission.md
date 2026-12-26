# CurseForge submission checklist

## Project fields

| Field | Value |
| --- | --- |
| Name | WhatsTheProfit (WTP) |
| File display name | WhatsTheProfit (WTP) v0.8.1 |
| File type | Release |
| Upload | `dist/0.8.1/WhatsTheProfit-0.8.1.zip` |
| File changelog | [Release notes](release-notes.md) |
| License | GNU General Public License version 3 (GPLv3), version 3 only |
| Suggested slug | whatstheprofit |
| Game and class | World of Warcraft / Addons |
| Primary category | Auction & Economy |
| Secondary category | Professions |
| Logo | [WhatsTheProfit.png](../branding/WhatsTheProfit.png) |
| Summary and description | [Copy each section separately](curseforge.md) |
| Gallery | [Capture order and English captions](curseforge-screenshots.md) |
| Source | https://github.com/kacttssw/WhatsTheProfit (verify public access first) |
| Price provider | [Auctionator](https://www.curseforge.com/wow/addons/auctionator) by plusmouse |

Set Auctionator as a required dependency for player installations so that
price estimates work on first use. The addon itself can load without prices.
Keep Auctionator separate from the uploaded ZIP.

## Before uploading

1. Verify the name and slug are available. Check that the selected license
   matches the release TOC and the license text in the archive.
2. Run the offline suite and build with `python tools/package_release.py`.
   Confirm both ZIPs match SHA256SUMS.txt. Test the extracted player ZIP
   on a clean installation with Auctionator. Record the exact build in
   [the test log](testing.md). Select only the verified Forever version.
3. Upload the player archive from the versioned directory under `dist/`.
   Verify the ZIP contains `WhatsTheProfit/WhatsTheProfit.toc`. Paste the
   English release notes into the file changelog. Keep the source archive
   and checksums with the GitHub release. Exclude test and preview builds.
4. Confirm the gallery hides personal information. Check that the links
   work for visitors before submitting for review.

See the [project submission guide](https://support.curseforge.com/support/solutions/articles/9000199552)
and [file types](https://support.curseforge.com/support/solutions/articles/9000197242).
