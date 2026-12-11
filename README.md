# Intune app protection policies (MAM) for iPhone / iPad

> **Use this when:** corporate data in Outlook, Teams and Office on iPhones must be protected, on personal (BYOD) devices, corporate-enrolled devices, or both.
> **Platforms:** Microsoft Intune, Entra ID P1, iOS/iPadOS  ·  **Effort:** 3–5 h + pilot week  ·  **Risk:** Medium (Conditional Access can lock users out)

> [!NOTE]
> **In plain words:** Staff want work email and Teams on their own iPhones, and the company wants its data protected. App protection does both: it guards the work data inside Outlook, Teams and Office (a PIN, no copy-paste into personal apps, remote wipe of work data only) without managing or seeing the rest of the phone.
>
> **Who it helps:** Organisations that let people use their own iPhones for work.  
> **What you end up with:** Work data protected on iPhones, with access allowed only through the protected apps.  
> **Real-world size:** 3–5 hours plus a pilot week. Test the sign-in rules carefully so nobody gets locked out.

**At a glance**

```mermaid
flowchart LR
  U["iPhone user<br/>BYOD"] --> CA["Conditional Access:<br/>require app protection"]
  CA --> APP["Outlook, Teams,<br/>Office apps"]
  P["Intune App<br/>Protection Policy"] -.-> APP
  APP --> D["Corporate data<br/>protected, no MDM"]
```

## Contents
- [Repository contents](#repository-contents)
- [1. Overview & scope](#1-overview--scope)
- [2. Review / discovery](#2-review--discovery)
- [3. Planning](#3-planning)
- [4. Deployment / configuration](#4-deployment--configuration)
- [5. Validation & testing](#5-validation--testing)
- [6. Rollback](#6-rollback)
- [7. Findings & exceptions (common in the field)](#7-findings--exceptions-common-in-the-field)
- [8. Lessons learned](#8-lessons-learned)
- [9. Close-out](#9-close-out)
- [References](#references)

## Repository contents
| Path | What it is |
|---|---|
| [`docs/step-by-step-portal.md`](docs/step-by-step-portal.md) | Every Intune and Entra screen in order, with the values to pick |
| [`docs/app-config-enrolled.md`](docs/app-config-enrolled.md) | Extra steps for corporate-enrolled iPhones (app config, managed apps) |
| [`docs/user-guide-iphone.md`](docs/user-guide-iphone.md) | One-page guide for staff: what to install, what changes |
| [`docs/troubleshooting.md`](docs/troubleshooting.md) | Symptom → check → fix, with where to look in the portals |
| [`policies/ca-require-app-protection-ios.json`](policies/ca-require-app-protection-ios.json) | Conditional Access policy body (report-only) for Graph |
| [`scripts/New-MamCaPolicy.ps1`](scripts/New-MamCaPolicy.ps1) | Create the CA policy from the JSON with your group and break-glass IDs |
| [`scripts/Export-AppProtectionPolicies.ps1`](scripts/Export-AppProtectionPolicies.ps1) | Export iOS app protection policies, apps and assignments to JSON (change record / close-out) |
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
Every screen and value for Phases 1–4 in order: [`docs/step-by-step-portal.md`](docs/step-by-step-portal.md).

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
App configuration policy (Managed devices) for Outlook/Teams/Office with `IntuneMAMUPN = {{userprincipalname}}`. Deploy the apps **via Intune** so they are managed. Full steps: [`docs/app-config-enrolled.md`](docs/app-config-enrolled.md).

### Phase 4 — Conditional Access (Entra → Protection → Conditional Access)
- Users: `MAM-iOS-Users` (exclude break-glass accounts)
- Target resources: Office 365
- Conditions: device platform **iOS**; client apps **Browser** + **Mobile apps and desktop clients**
- Grant: **Require app protection policy**
- State: **Report-only** → review sign-in logs → **On**
- Optional second policy: block legacy auth / Exchange ActiveSync on iOS (stops the native Mail app)

Or create the same policy from [`policies/ca-require-app-protection-ios.json`](policies/ca-require-app-protection-ios.json) (it is created in report-only):
```powershell
# The script connects with Policy.ReadWrite.ConditionalAccess, Policy.Read.All, Group.Read.All, User.Read.All
.\scripts\New-MamCaPolicy.ps1 -GroupName MAM-iOS-Users -BreakGlassUpn bg1@contoso.com,bg2@contoso.com -WhatIf
.\scripts\New-MamCaPolicy.ps1 -GroupName MAM-iOS-Users -BreakGlassUpn bg1@contoso.com,bg2@contoso.com
```

Before the pilot, send staff [`docs/user-guide-iphone.md`](docs/user-guide-iphone.md) (what to install, what changes).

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

Monitoring: Intune → Apps → Monitor → **App protection status**; reports per user/app. Scripted check-in report:
```powershell
# Which users/apps have checked in, app versions, stale check-ins
.\scripts\Get-MamRegistrationReport.ps1 -Platform iOS -StaleDays 30 | Export-Csv mam-report.csv -NoTypeInformation
```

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

More symptoms and where to look in each portal: [`docs/troubleshooting.md`](docs/troubleshooting.md).

## 8. Lessons learned
1. Always start CA in **report-only**, and always exclude break-glass accounts.
2. Explain to users **what changes** (PIN, links in Edge, no Notes paste) before the pilot. Most tickets are expectation gaps.
3. APP targets **users**. Device groups do nothing here.

## 9. Close-out
- [ ] Policies exported as the change record:
  ```powershell
  .\scripts\Export-AppProtectionPolicies.ps1 -OutDir .\export
  ```
- [ ] CA policy JSON saved and the policy switched from report-only to **On**
- [ ] End-user one-pager published ([`docs/user-guide-iphone.md`](docs/user-guide-iphone.md))
- [ ] Help desk knows the **selective wipe** procedure (Intune → Apps → App selective wipe → Create wipe request)

---

## Symptoms and error messages this guide helps with

If you searched for one of these, you're in the right place:

- **"Your organization's data cannot be pasted here" on iPhone**: App protection policy restricts copy and paste to managed apps.
- **Intune app protection policy not applying on iOS**: User not targeted, app not signed in with work account, or check-in delay.
- **Conditional Access "Require app protection policy" for iOS**: Policy setup and pilot.
- **Outlook asks to install Microsoft Authenticator or Company Portal**: Broker app requirement for MAM.

## References
**Microsoft Learn**
- [App protection policies overview](https://learn.microsoft.com/intune/app-management/protection/overview) · [Create and assign](https://learn.microsoft.com/intune/app-management/protection/create-policy)
- [iOS/iPadOS app protection policy settings](https://learn.microsoft.com/intune/app-management/protection/ref-settings-ios)
- [Data protection framework (levels 1–3)](https://learn.microsoft.com/intune/app-management/protection/data-protection-framework)
- [Microsoft Intune protected apps](https://learn.microsoft.com/intune/app-management/ref-protected-apps)
- [App configuration policies for managed iOS/iPadOS devices](https://learn.microsoft.com/intune/app-management/configuration/configure-managed-ios)
- [Monitor app protection policies](https://learn.microsoft.com/intune/app-management/protection/monitor-policies) · [Wipe only corporate data](https://learn.microsoft.com/intune/app-management/protection/wipe-corporate-data)
- [Conditional Access: require approved client apps or app protection policy](https://learn.microsoft.com/entra/identity/conditional-access/policy-all-users-approved-app-or-app-protection)
- [Conditional Access: block legacy authentication](https://learn.microsoft.com/entra/identity/conditional-access/policy-block-legacy-authentication)
- [Report-only mode](https://learn.microsoft.com/entra/identity/conditional-access/concept-conditional-access-report-only) · [Grant controls](https://learn.microsoft.com/entra/identity/conditional-access/concept-conditional-access-grant)
- [Manage emergency access (break-glass) accounts](https://learn.microsoft.com/entra/identity/role-based-access-control/security-emergency-access)
- [Create conditionalAccessPolicy (Graph)](https://learn.microsoft.com/graph/api/conditionalaccessroot-post-policies)
