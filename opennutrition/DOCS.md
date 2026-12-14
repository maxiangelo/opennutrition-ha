# openNutrition

[openNutrition](https://github.com/DuarteSantos8/openNutrition) (food, supplement and body-weight
tracker, sister app of openGym) as a Home Assistant add-on. One add-on is the whole server: the
official openNutrition image plus its own PostgreSQL 17.

## Open it

`http://<your Home Assistant address>:3010`, e.g. `http://192.168.178.142:3010`. The first account
you create becomes the admin. It does not open in the sidebar: openNutrition does not allow being
shown inside another page.

## Options

| Option | What it does |
|---|---|
| `app_url` | The address people open. Set it to exactly what is in the browser bar. Passkeys are bound to it. Blank = `http://homeassistant.local:3010`. |
| `registration_open` | Off = new accounts need an invite code from the admin (Settings, Account, Invites). |
| `opengym_url` | Your openGym address, suggested when linking openGym. |

## HTTPS

The barcode scanner in the browser and passkeys need HTTPS. Put a reverse proxy with a certificate
in front of port 3010 (it has to be its own host name; Nabu Casa only forwards Home Assistant
itself) and set `app_url` to that `https://` address. Without it, sign in with a password.

## Data and backups

Everything lives in the add-on's folder (`/data`): the database in `postgres/`, kept photos in
`uploads/`. Home Assistant backups include it; the add-on stops for the few seconds a backup takes
so the database is copied whole.

## Updates

This repository checks every hour for a new openNutrition release, tests that the add-on starts
with it and then publishes it as the add-on's next version. Turn on auto-update for the add-on to
have Home Assistant install it by itself (it makes a backup first if that is enabled).

Not included: the starter food list (`db:seed`). Foods come from Open Food Facts by barcode and
search.
