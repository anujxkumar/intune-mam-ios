# Intune app protection policies (MAM) for iPhone / iPad

> **Use this when:** corporate data in Outlook, Teams and Office on iPhones must be protected, on personal (BYOD) devices, corporate-enrolled devices, or both.
> **Platforms:** Microsoft Intune, Entra ID P1, iOS/iPadOS  ·  **Effort:** 3–5 h + pilot week  ·  **Risk:** Medium (Conditional Access can lock users out)

## Repository contents
| Path | What it is |
|---|---|
| [`docs/step-by-step-portal.md`](docs/step-by-step-portal.md) | Every Intune and Entra screen in order, with the values to pick |
| [`docs/app-config-enrolled.md`](docs/app-config-enrolled.md) | Extra steps for corporate-enrolled iPhones (app config, managed apps) |
| [`docs/user-guide-iphone.md`](docs/user-guide-iphone.md) | One-page guide for staff: what to install, what changes |
| [`docs/troubleshooting.md`](docs/troubleshooting.md) | Symptom → check → fix, with where to look in the portals |
| [`policies/ca-require-app-protection-ios.json`](policies/ca-require-app-protection-ios.json) | Conditional Access policy body (report-only) for Graph |
| [`scripts/New-MamCaPolicy.ps1`](scripts/New-MamCaPolicy.ps1) | Create the CA policy from the JSON with your group and break-glass IDs |
| [`scripts/Export-AppProtectionPolicies.ps1`](scripts/Export-AppProtectionPolicies.ps1) | Export iOS app protection policies, apps and assignments to JSON (handover / change record) |
| [`scripts/Get-MamRegistrationReport.ps1`](scripts/Get-MamRegistrationReport.ps1) | Which users/apps have checked in with MAM, app versions, last sync → CSV |


---

## 1. Overview & scope
Protect data **inside** Intune-SDK apps (copy/paste, save-as, PIN, wipe) without managing the whole phone, and force iOS access through those apps with Conditional Access.

---

## 2. Review / discovery
| Question | Why |
|---|---|
| BYOD, corporate-enrolled, or both? | Decides the policy targeting (unmanaged / managed / all) |
| Licensing: Intune + Entra ID P1 (Business Premium / E3 / E5 / EMS)? | Required |
| Which apps? Outlook, Teams, Office, OneDrive, Edge, LOB apps? | Only Intune-SDK apps can be protected; native Mail/Safari **cannot** |
| Existing CA policies touching iOS / Exchange ActiveSync? | Avoid conflicts and lockouts |
| Data rules: can users save to personal storage? Print? Copy out? | Drives the data protection settings |

---

## 3. Planning
| Decision | Recommendation |
|---|---|
| Assignment | **User groups** (APP targets users, not devices) |
| Pilot | IT + 5 users for one week |
| CA mode | **Report-only** first, then On |
| Grant control | *Require app protection policy* (the "approved client app" grant is being retired) |
| Broker | Microsoft Authenticator required on unenrolled iPhones |
| Enrolled devices | Plus an app configuration policy with `IntuneMAMUPN` |

---

## 4. Deployment / configuration

### Phase 1 — Group
Entra → Groups → new Security group `MAM-iOS-Users`.

### Phase 2 — App protection policy (Intune → Apps → App protection policies → Create → iOS/iPadOS)
**Apps:** target all device types (or unmanaged only for BYOD); public apps = *Core Microsoft apps* + Edge.

**Data protection (recommended baseline)**
| Setting | Value |
|---|---|
| Backup org data to iTunes/iCloud | Block |
| Send org data to other apps | Policy managed apps (with "open-in" exceptions only if needed) |
| Receive data from other apps | All apps (or policy managed for stricter) |
| Save copies of org data | Block, allow OneDrive for Business / SharePoint |
| Restrict cut/copy/paste | Policy managed apps with paste in |
| Third-party keyboards | Block |
| Open links in | Microsoft Edge |
| Org data notifications | Block org data |

**Access requirements:** PIN (6 digits, Face ID/Touch ID allowed), re-check after 30 min, work/school credentials on PIN reset.

**Conditional launch**
| Condition | Action |
|---|---|
| Max PIN attempts 5 | Reset PIN |
| Offline grace period 720 min | Block access |
| Offline 90 days | Wipe data |
| Jailbroken device | Block access |
| Min OS version (N-1) | Warn → Block after grace |

**Assign** to `MAM-iOS-Users`.

### Phase 3 — Enrolled devices only
App configuration policy (Managed devices) for Outlook/Teams/Office with `IntuneMAMUPN = {{userprincipalname}}`. Deploy the apps **via Intune** so they are managed.

### Phase 4 — Conditional Access (Entra → Protection → Conditional Access)
- Users: `MAM-iOS-Users` (exclude break-glass accounts)
- Target resources: Office 365
- Conditions: device platform **iOS**; client apps **Browser** + **Mobile apps and desktop clients**
- Grant: **Require app protection policy**
- State: **Report-only** → review sign-in logs → **On**
- Optional second policy: block legacy auth / Exchange ActiveSync on iOS (stops the native Mail app)

---

## 5. Validation & testing
| Test on a pilot iPhone | Expected |
|---|---|
| Install Authenticator + Outlook, sign in | "Your organization is protecting its data" → PIN setup |
| Copy email text → paste into Notes | Blocked / message |
| Save attachment | Only OneDrive/SharePoint offered |
| Tap a link | Opens in Edge |
| Native Mail app with work account | Blocked by CA |
| Edge `about:intunehelp` | Shows the policy applied |

Monitoring: Intune → Apps → Monitor → **App protection status**; reports per user/app.

---

## 6. Rollback
Set the CA policy to **Off** (immediate relief). Unassign the APP group, and the policy is removed at the next app check-in.

---

## 7. Findings & exceptions (common in the field)
| Symptom | Root cause | Fix |
|---|---|---|
| Policy not applied | User not in the assigned *user* group / app not in the policy / personal account signed in | Fix the assignment; sign in with the work account; wait ~15 min; restart the app |
| CA blocks the app on BYOD | Authenticator not installed | Install Authenticator (broker) |
| Enrolled device ignores APP | `IntuneMAMUPN` missing or the app not Intune-deployed | Add the app config; redeploy the app |
| Users can't open attachments in a needed app | "Send org data" too strict | Add a specific open-in exception |

## 8. Lessons learned
1. Always start CA in **report-only**, and always exclude break-glass accounts.
2. Explain to users **what changes** (PIN, links in Edge, no Notes paste) before the pilot. Most tickets are expectation gaps.
3. APP targets **users**. Device groups do nothing here.

## 9. Handover
Policy export (settings table above), CA policy JSON, end-user one-pager, **selective wipe** procedure (Apps → App selective wipe → Create wipe request).
