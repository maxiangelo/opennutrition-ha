# openNutrition for Home Assistant

Home Assistant add-on repository for [openNutrition](https://github.com/DuarteSantos8/openNutrition),
the self-hosted food tracker and sister app of openGym. Unofficial; not made by the openNutrition
author.

Add it in Home Assistant: Settings, Add-ons, Add-on store, ⋮, Repositories, and paste
`https://github.com/maxiangelo/opennutrition-ha`. Details: [opennutrition/DOCS.md](opennutrition/DOCS.md).

New openNutrition releases are picked up automatically (`.github/workflows/upstream-sync.yml`):
every hour the workflow checks for a release, builds and starts the add-on with it
(`tools/smoke.sh`) and, if it works, commits the new version.

openNutrition is AGPL-3.0; the add-on files here are under the same licence.
