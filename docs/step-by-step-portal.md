# Step by step in the portals

## 0. Before you start
- [ ] Licences: Intune + Entra ID P1 for every pilot user.
- [ ] Two **break-glass** accounts exist and are excluded from all CA policies.
- [ ] List of existing CA policies that include iOS or "All cloud apps" (check for overlaps).

## 1. Group
**Entra admin center → Groups → All groups → New group**
- Group type: Security · Name: `MAM-iOS-Users` · Membership: Assigned
- Add the pilot users (IT + ~5 users).

## 2. App protection policy
**Intune admin center → Apps → Protection → Create policy → iOS/iPadOS**
1. **Basics:** Name `APP-iOS-Baseline`, description with the date and owner.
2. **Apps:**
   - *Target to apps on all device types:* **Yes** (or **No** → *Unmanaged* for BYOD only)
   - *Public apps:* **Select public apps** → Microsoft Outlook, Teams, Word, Excel, PowerPoint, OneDrive, OneNote, Edge, (Microsoft 365 Copilot app if used)
3. **Data protection:** values from the README table. Pay attention to:
   - *Save copies of org data:* Block → *Allow user to save copies to selected services:* OneDrive for Business, SharePoint
   - *Open data into org documents:* Block → allow OneDrive for Business, SharePoint, Camera (so users can attach photos)
   - *Restrict web content transfer with other apps:* Microsoft Edge
4. **Access requirements:** PIN for access = Require; type = Numeric; length 6; Touch ID/Face ID instead of PIN = Allow; recheck after 30 minutes.
5. **Conditional launch:** rows from the README. Add *Min OS version* with action **Warn** for the pilot.
6. **Assignments:** Included groups → `MAM-iOS-Users`.
7. **Create**.

## 3. Conditional Access
**Entra admin center → Protection → Conditional Access → Policies → New policy**
| Field | Value |
|---|---|
| Name | `CA-iOS-Require-APP` |
| Users → Include | `MAM-iOS-Users` |
| Users → Exclude | break-glass accounts |
| Target resources | Office 365 |
| Conditions → Device platforms | Include: iOS |
| Conditions → Client apps | Browser; Mobile apps and desktop clients |
| Grant | Grant access → **Require app protection policy** |
| Enable policy | **Report-only** |

Or create it with [`scripts/New-MamCaPolicy.ps1`](../scripts/New-MamCaPolicy.ps1).

## 4. Pilot week
1. Pilot users install **Microsoft Authenticator** and **Outlook**, sign in.
2. Daily: **Entra → Sign-in logs** → filter *Conditional Access = Report-only: Failure*. Each failure is a user who'd be blocked. Fix (install Authenticator, use Outlook not native Mail) before going live.
3. **Intune → Apps → Monitor → App protection status** → pilot users show the policy as *Checked in*.

## 5. Go live
- CA policy → **On**.
- Add users to `MAM-iOS-Users` in batches (department by department).
- Switch *Min OS version* from Warn to **Block** after the grace period you announced.
