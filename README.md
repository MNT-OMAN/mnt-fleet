# MNT Fleet: driver check-in and trip times

**fleet.modernnationaltech.com**

- **Drivers** (`/`): log in with mobile number and PIN, pick a sector and truck, then tap at each stage. They photograph the weighbridge ticket and the signed POD. The app works with no signal and sends everything when the signal comes back. It is in English and Urdu.
- **You** (`/admin`): see a live board of every truck, the trips with loading, border and offloading times, and the photos. You can correct times, approve trips, see reports and download a CSV.

Everything runs on your Cloudflare account. For 10 trucks it should fit inside Cloudflare's free limits.

---

## What's in this folder

| Path | What it is |
|---|---|
| `public/` | The driver app (`index.html`, `app.js`) and the admin panel (`admin/`) |
| `functions/api/[[path]].js` | The server: logins, check-ins, photos, admin |
| `schema.sql` | Database tables plus your two sectors. You run it once. |
| `dev/` | Local test server and automatic tests. It is not published. |

---

## Setup (about 30–40 minutes, all in the Cloudflare dashboard)

### 1. Put the code on GitHub
1. On GitHub, create a new **private** repository called `mnt-fleet`.
2. Upload everything in this folder: **Add file → Upload files**, drag the files in, then **Commit**.
   - Keep the folder structure exactly as it is (`public/`, `functions/`, `schema.sql`, …).

### 2. Create the database (D1)
1. In Cloudflare, go to **Storage & Databases → D1 SQL Database → Create**.
2. Name it `mnt-fleet` and click **Create**.
3. Open it and go to the **Console** tab.
4. Paste the whole of `schema.sql` and click **Execute**.
   - You should see tables created, and your two sectors added.

### 3. Create photo storage (R2)
1. Go to **Storage & Databases → R2 → Create bucket**.
2. Name it `mnt-fleet-files` and click **Create**.
   - Cloudflare asks for a payment card the first time you turn on R2. The first 10 GB are free. Photos are shrunk on the phone to about 300 KB each, so years of trips should fit.

### 4. Create the app (Pages)
1. Go to **Workers & Pages → Create → Pages → Connect to Git** and choose `mnt-fleet`.
2. Fill in the build settings:
   - Framework preset: **None**
   - Build command: *(leave empty)*
   - Build output directory: `public`
3. Click **Save and Deploy**.

### 5. Connect the database, the storage and your password
In the Pages project, go to **Settings**:
1. **Bindings → Add**:
   - **D1 database**: variable name `DB`, database `mnt-fleet`
   - **R2 bucket**: variable name `FILES`, bucket `mnt-fleet-files`
2. **Variables and Secrets → Add**:
   - Type **Secret**, name `ADMIN_PASSWORD`, value: a strong password of at least 10 characters. Don't share it.
3. Go to **Deployments**, and on the latest deployment click **⋯ → Retry deployment**. The settings only apply after this new deployment.

### 6. Use your domain
1. In the Pages project, go to **Custom domains → Set up a custom domain**.
2. Enter `fleet.modernnationaltech.com` and confirm.
   - Cloudflare adds the DNS record for you, because your domain is already on Cloudflare.

### 7. Extra lock on the admin panel (recommended)
This is the same protection big companies use. Before the password page even appears, you also need a one-time code sent to your email.

1. Go to **Zero Trust → Access → Applications → Add an application → Self-hosted**.
2. Application domain: `fleet.modernnationaltech.com`, path `admin`.
   - Add a second domain line with the same domain and the path `api/admin`.
3. Policy: **Allow**, then Include → **Emails** → your email address.
4. Login method: **One-time PIN**.

Driver pages are not affected. Drivers keep using their mobile number and PIN.

### 8. First use
1. Open `https://fleet.modernnationaltech.com/admin` and log in.
2. **Sectors**: check the two routes. You can put the real border post name in place of "Oman–UAE border".
3. **Trucks**: add your 10 trucks.
4. **Drivers**: add each driver with name, mobile number (starting with 968) and a 6-digit PIN. The panel shows you a message to send them.

---

## Message to send drivers (WhatsApp)

> **MNT Fleet app**
> Open: https://fleet.modernnationaltech.com
> Mobile: 968XXXXXXXX · PIN: XXXXXX
> **iPhone:** open in Safari → Share → *Add to Home Screen*
> **Android:** open in Chrome → ⋮ → *Add to Home screen* / *Install app*
> Tap the green button at every stage. Take photos of the weighbridge ticket and the signed POD.
>
> **MNT Fleet ایپ**
> کھولیں: https://fleet.modernnationaltech.com
> موبائل: 968XXXXXXXX · پن: XXXXXX
> **آئی فون:** سفاری میں کھولیں ← شیئر ← *Add to Home Screen*
> **اینڈرائیڈ:** کروم میں کھولیں ← ⋮ ← *Add to Home screen*
> ہر مرحلے پر سبز بٹن دبائیں۔ ویٹ برج ٹکٹ اور دستخط شدہ POD کی تصویر لیں۔

---

## How it works (in short)

**Stages:**
1. Reported at loading point
2. Loaded
3. At border
4. Cleared border
5. Reported at offloading point
6. Offloaded
7. Back at base (optional)

From these the app works out the time for loading, driving to the border, border clearance, driving to the site, offloading and the return. These stages are the same ones your Trip Time and Invoice Calculator uses.

**Groups:** the first driver taps "Start a new group", and the others choose "Join". When anyone taps a stage with "Also check in my group" ticked, every truck in the group gets that time. This applies to arriving at loading, at the border, clearing the border, arriving at offloading and returning to base. **Loaded** and **Offloaded** are always per truck, because each truck has its own ticket and POD.

**Finishing a trip:** a driver can only finish once the trip has all of these:
- the Offloaded time
- the OBD number
- the net load
- a weighbridge photo
- a POD photo

**Times cannot be faked:**
- With signal, the time is the server's clock, not the phone's.
- With no signal, the time is saved on the phone. It is corrected for any difference in the phone's clock, sent later, and marked "Sent later" in the admin panel.
- Each check-in also saves the GPS location, which you can open on a map.
- A driver can undo a wrong tap within 10 minutes. After that, only you can change a time, and the original time stays on record.

**Security:**
- PINs are stored scrambled (hashed with PBKDF2), never as plain text.
- After 5 wrong tries, that login is locked for 15 minutes.
- Switching a driver off logs them out at once.
- Drivers can only see their own trips and photos.

---

## Testing on a computer (optional, for a developer)

You need Node 22 or newer.

```
node dev/server.mjs          # http://localhost:8788  (admin password: localadmin123)
node dev/test-api.mjs        # 49 automatic checks of the server
```

## Ideas for phase 2
- **Location prompts:** the phone suggests "You're at the border, check in?" when it arrives there.
- **Reading the ticket photo:** the weight and OBD number are filled in automatically from the weighbridge photo.
- **WhatsApp alerts:** the client gets a message when a truck is loaded or delivered.
- **Invoice link:** approved trips go straight into the Trip Time and Invoice Calculator.
- **GPS trackers:** once you fit trackers, they do most check-ins automatically.
