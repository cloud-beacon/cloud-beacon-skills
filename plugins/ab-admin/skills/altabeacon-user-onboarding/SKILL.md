---
name: altabeacon-user-onboarding
description: Onboard new people into the Alta Beacon Microsoft 365 tenant end to end - naming convention, duplicate checks, account creation with temporary passwords, MFA, Microsoft 365 license assignment, Visual Studio subscriptions for developers, adding them to the Alta Beacon Power Platform environment for time entry, and the welcome email. Use when someone asks to add, onboard, or create accounts for new people at Alta Beacon, or to "set someone up with an altabeacon.com address".
---

# Alta Beacon user onboarding

The checklist for adding a person to Alta Beacon. Needs a Microsoft 365 admin in the Alta Beacon
tenant and the Azure CLI (`az`); time entry also needs the Power Platform CLI (`pac`).

## Read the tenant details first

Tenant IDs, the admin and break-glass accounts, license defaults, the time-entry environment, its
security role and app link are **not in this repo** (it's public). They're on the GBrain page
**"Alta Beacon tenant admin reference"** - search GBrain for that title and read it before doing
anything. If you can't read it, stop and ask Chad Dalton; don't guess any value.

## Rules

- **Naming:** `<first initial><last name>@altabeacon.com`, lowercase, no spaces, hyphens,
  apostrophes or accents (Adrian Ordoñez -> `aordonez`; William Dos Santos -> `wdossantos`).
  The display name keeps accents. On a collision (same initial + last name), stop and ask - don't
  invent a suffix.
- **Approval:** show the final table (name -> address, plan) and get an explicit yes before
  creating accounts, assigning licenses, or adding people to the environment. Approval for one
  batch doesn't cover the next.
- **Never touch the break-glass account** named on the GBrain page.
- **Passwords** go only to a local file outside every repo. Never print them in chat, commit
  them, or put them in the welcome email.
- **Buying anything** (licenses, Visual Studio) is Chad's decision and Chad's action.
- Keep pricing out of anything the team may open.

## Steps

1. **Get the list:** full first and last name, **country** (usage location decides which licenses
   can be assigned) and **time zone** for each person. Time zone matters for time entry: Dataverse
   stamps entries in the user's own zone, so a wrong one shifts hours onto the wrong day. Record
   each person's country and time zone on the GBrain page.
2. **Sign in** to the Alta Beacon tenant (MFA required):
   `az login --tenant <tenant id> --scope "https://graph.microsoft.com//.default"`
3. **Input CSV** (UTF-8): `FirstName,LastName` plus optional `Alias`, `UsageLocation` (two-letter
   country, default `US`) and `TimeZone` (kept for the time-entry step; the script ignores it).
   To fix a country later: `PATCH /users/<upn>` with `{"usageLocation":"IN"}`.
4. **Dry run:** `scripts/new-users.ps1 -TenantId <id> -InputCsv <csv>`. Reports what would be
   created and flags any address already in use. Writes nothing.
5. **Approval**, then **create:** add `-Create`. Accounts are enabled, have a usage location, and a
   random temporary password that must be changed at first sign-in. Passwords are saved to
   `~/.cloudbeacon/altabeacon-new-users-<date>.csv`. MFA is enforced tenant-wide by security
   defaults, so there's nothing to set per user.
6. **Microsoft 365 license:** the default plan is on the GBrain page. Free seats come first (the
   yearly partner pack includes some):
   - `scripts/new-users.ps1 -TenantId <id> -ShowLicenses` lists free seats per plan.
   - `scripts/new-users.ps1 -TenantId <id> -InputCsv <csv> -AssignOnly` assigns the default plan
     (`-SkuPartNumber <sku>` for another; propose a swap, don't make it on your own).
   - Anyone without a seat is listed as `NEEDS APPROVAL: buy N more`. Ask before any purchase.
7. **Visual Studio (developers only):** first a free partner-pack subscription in the Visual Studio
   Subscriptions admin portal (https://manage.visualstudio.com -> Add -> Add individual, to the
   altabeacon.com address); if none is free, ask approval to buy a monthly Visual Studio
   Professional subscription. Graph and the script can't do this step. Ask who counts as a
   developer if it isn't clear.
8. **Time entry:** add them to the environment on the GBrain page with its security role. If the
   environment lives in a different tenant than the account, the person needs an identity there
   first (their existing account there, or a guest invite of their altabeacon.com address sent with
   `sendInvitationMessage: false`), plus the time-entry license in that tenant. Then:
   ```
   pac auth create --tenant <environment tenant id>
   pac admin assign-user --environment <environment url> --user <user in that tenant> --role "<security role>"
   ```
   Dataverse won't add an unlicensed user, so license first.

   **Then set their Dataverse time zone** - new users get the environment's zone, not theirs.
   Token: `az account get-access-token --tenant <environment tenant id> --resource <environment url>`.
   Find the id (`GET /api/data/v9.2/systemusers?$filter=domainname eq '<user>'&$select=systemuserid`),
   then `PATCH /api/data/v9.2/usersettingscollection(<systemuserid>)` with `{"timezonecode": N}`
   and read it back. Codes: Eastern (US & Canada) 35, Central 20, Mountain 10, Arizona 15,
   Pacific 4, Mexico City 29, India 190, Madrid/Paris 105.

   **Mailbox time zone** (once the license has created the mailbox): `PATCH /users/<upn>/mailboxSettings`
   with `{"timeZone":"<Windows name>"}` - e.g. `Eastern Standard Time`, `Central Standard Time`,
   `Mountain Standard Time`, `US Mountain Standard Time` (Arizona), `Pacific Standard Time`,
   `Central Standard Time (Mexico)`, `India Standard Time`, `Romance Standard Time` (Spain). Needs
   `MailboxSettings.ReadWrite`; if the `az` token gets a 403, use the Exchange admin center or let
   the person pick it at first Outlook sign-in.
9. **Welcome email:** fill `templates/welcome-email.md` and hand the finished text to Chad (or an
   Outlook draft). Never send it; the temporary password goes separately (Teams, text, or phone).
10. **Hand-off:** where the password file is (delete it after distributing). If licensing is
    pending, suggest holding passwords until it's done - first sign-in starts the 14-day MFA clock.
11. **Guest cleanup:** if the person already had a guest account in the tenant, offer to remove it
    once they're on the new account.

## What doesn't work

- **Azure CLI can't read or change tenant security policy** (security defaults, Conditional
  Access, per-user MFA): reads return 403 or empty. Policy changes are done in entra.microsoft.com.
- **Device-code sign-in is blocked** by security defaults (`AADSTS530035`), so don't use
  `Connect-MgGraph -UseDeviceCode` or a device-code flow against this tenant.
- **Per-user MFA isn't an option** while security defaults is on.
- **Keep the script ASCII-only:** Windows PowerShell 5.1 misreads BOM-less UTF-8.
