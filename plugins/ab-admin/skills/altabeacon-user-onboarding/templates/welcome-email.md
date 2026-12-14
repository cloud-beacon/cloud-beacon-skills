# Alta Beacon welcome email

Send to the person's **current** address (old Cloud Beacon / VuAlta / personal email), from Chad.
**Never put the temporary password in this email.** Send it separately - Teams chat, text, or phone -
so one intercepted message doesn't hand over the account.

Fill every `{{...}}` (`{{TimeEntryUrl}}` is on the GBrain page "Alta Beacon tenant admin reference"); delete the developer paragraph for non-developers. US English, Chad's business
voice: short, direct, warm. No pricing or license costs.

---

**Subject:** Your Alta Beacon account is ready

Hi {{FirstName}},

Your Alta Beacon Microsoft 365 account is set up. Here's what you need to get started.

**Your new account**
- Email and sign-in: **{{Upn}}**
- I'll send your temporary password separately.

**First sign-in (about 5 minutes)**
1. Go to https://www.office.com and sign in with your new address and the temporary password.
2. You'll be asked to choose a new password.
3. You'll then be asked to set up the Microsoft Authenticator app on your phone. This is required for every Alta Beacon account. You can postpone it for up to 14 days, but setting it up now saves a lockout later.

**Email, Teams and OneDrive**
{{MailboxLine}}

**Time entry**
Please enter your time in the Alta Beacon time entry app: {{TimeEntryUrl}}
{{TimeEntryNote}}

**For developers: Visual Studio**
Your Visual Studio subscription has been assigned to {{Upn}}. You'll get a separate email from Microsoft; sign in at https://my.visualstudio.com with your Alta Beacon account to activate it.

If anything doesn't work, just reply here or message me on Teams.

Thanks, and welcome to Alta Beacon.

---

`{{TimeEntryNote}}` options (the environment is still in the Cloud Beacon tenant):
- Kept their Cloud Beacon account: "For now, sign in to time entry with your {{OldUpn}} account. We'll let you know when it moves to your Alta Beacon account."
- Invited as a guest: "Sign in with your new Alta Beacon account. The first time, you'll be asked to accept access to the Cloud Beacon organization; that's expected."

`{{MailboxLine}}` options:
- Licensed: "Your mailbox, Teams and OneDrive are active now. Please start using your new address for Alta Beacon work."
- Not yet licensed: "Your mailbox, Teams and OneDrive will be turned on shortly. I'll let you know when they're ready. Until then, keep using your current address."
