# Troubleshooting

| Symptom | Check | Fix |
|---|---|---|
| No "organization is protecting" prompt | Intune → Apps → Monitor → **App protection status** → user → is the app listed? | User in `MAM-iOS-Users`? App in the policy? Signed in with the **work** account (not a personal Microsoft account)? Force-close and reopen; allow up to 30 min for first check-in |
| "You can't get there from here" in Outlook | Entra **Sign-in logs** → failure → *Conditional Access* tab | Usually Authenticator missing (no broker) or user on an old app version; install/update |
| Native Mail still syncs | Sign-in logs: client app = Exchange ActiveSync | Add a CA policy blocking EAS/legacy auth for iOS, or include *Exchange ActiveSync clients* in client apps |
| Can't attach photos | Policy: *Open data into org documents* | Allow **Camera** and **Photo library** in the allowed sources |
| Links open in Safari | *Restrict web content transfer* | Set to Microsoft Edge; Edge must be installed |
| Enrolled phone shows "unmanaged" | `about:intunehelp` in Edge | Add `IntuneMAMUPN` app config; redeploy the app as managed ([app-config-enrolled.md](app-config-enrolled.md)) |
| User locked out after too many PIN attempts | Conditional launch: Max PIN attempts | User taps *Forgot PIN* → reauth with work credentials |

**Logs from the device:** Edge → `about:intunehelp` → *Get started* → share logs → send to IT. Or Outlook → Settings → Help & Feedback → Collect diagnostics.

**Selective wipe:** Intune → Apps → **App selective wipe** → Create wipe request → user → device → removes work data from the protected apps on next launch.
