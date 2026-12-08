# Corporate-enrolled iPhones

On enrolled (MDM-managed) devices, the app must know which user is the **managed** identity, otherwise the app protection policy targeted at *managed* devices won't apply.

## 1. Deploy the apps as managed apps
**Intune → Apps → iOS/iPadOS → Add → iOS store app** → Outlook, Teams, Office, Edge, OneDrive → assignment **Required** to the device/user group. Apps already installed by the user can be taken over if *Make app MDM managed if user installed* is set (supervised devices).

## 2. App configuration policy
**Intune → Apps → Configuration → Create → Managed devices**
- Platform: iOS/iPadOS · Targeted app: one policy per app (Outlook, Teams, ...)
- **Configuration settings format:** Use configuration designer
| Key | Type | Value |
|---|---|---|
| `IntuneMAMUPN` | String | `{{userprincipalname}}` |
| `IntuneMAMOID` | String | `{{userid}}` |
- Outlook also: *Configure email account settings* → Yes, Modern auth, username = UPN.
- Assign to the same users/devices as the apps.

## 3. Check on the device
- **Settings → General → VPN & Device Management → Management profile → Apps:** the apps are listed as managed.
- Edge → `about:intunehelp` → *View Intune app status* → the app shows the policy and the managed UPN.

## Common pitfalls (from documentation)
- `IntuneMAMUPN` must be set on **every** managed app that has an app protection policy for managed devices, or the app reports as unmanaged.
- Apps installed by the user before enrollment stay unmanaged on unsupervised devices. Reinstall them from Company Portal.
