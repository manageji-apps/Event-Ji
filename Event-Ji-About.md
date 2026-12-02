![Event Ji logo](Event-Ji-logo.png)

# Event Ji

**Event Management System**

Plans and runs events: budget, vendors, guests, tasks, registrations and day-of coordination.

Event Ji runs on **Android phones** and **Windows PCs**, keeps working **without internet**, and shares your organisation's data safely between everyone who uses it.

---

## Who is it for?

Everyone in your organisation gets a role, and sees only what that role needs.

| Role | What they can do |
|---|---|
| **Organisation Admin** | Everything: events, budget, vendors, guests, users and reports. |
| **Event Manager** | All data and budget, approvals, reports. |
| **Coordinator** | Tasks, vendors, guests, schedule and check-in. |
| **Finance** | Budget lines, vendor payments and reports. |
| **Volunteer / Team Member** | Own assigned tasks and guest check-in. |
| **Client** | Own event: progress, tasks and schedule. |

---

## What you can manage

Event Ji has 6 main areas:

- **Events**
- **Tasks and timeline**
- **Guests and registration**
- **Vendors and bookings**
- **Budget and payments**
- **Schedule and run sheet**

### Events

**You record:** Event name, Type, Date, Venue, Client, Client mobile (logs in with this), Expected guests, Budget, Planned cost, Actual cost, Income, Status, Final report / closure notes.
- **Type:** Wedding / Conference / Corporate / Birthday / Concert / Exhibition / Other
- **Status:** Planning / Confirmed / Live / Closed / Cancelled
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.
- **Shows what belongs to it:** tasks, guests, vendors, budget, run sheet, on the same screen.
- **One-tap actions:** “Confirm”, “Close event”, “Cancel”. Available to: Organisation Admin, Event Manager.
- **One-tap action:** “Go live”. Available to: Organisation Admin, Event Manager, Coordinator.

### Tasks and timeline

**You record:** Event, Task, Owner, Owner mobile (logs in with this), Due date, Depends on (task), Status, Notes.
- **Status:** To do / In progress / Blocked / Done
- **Linked to:** event, task, so you pick them from a list instead of retyping.
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.
- **One-tap actions:** “Start”, “Blocked”, “Done”. Available to: Organisation Admin, Event Manager, Coordinator, Volunteer / Team Member.

### Guests and registration

**You record:** Event, Guest name, Mobile, Category, RSVP, Persons with this pass, Table / seat, Pass number, Checked in at.
- **Category:** Guest / VIP / Speaker / Sponsor / Staff / Media
- **RSVP:** Invited / Yes / No / Maybe
- **Linked to:** event, so you pick them from a list instead of retyping.
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.
- **One-tap action:** “Check in”. Available to: Organisation Admin, Event Manager, Coordinator, Volunteer / Team Member.

### Vendors and bookings

**You record:** Event, Vendor, Service, Contact, Quote, Advance paid, Balance, Balance due on, Status.
- **Service:** Caterer / Decorator / Sound and light / Photographer / Venue / Transport / Other
- **Status:** Quoted / Booked / Delivered / Cancelled
- **Linked to:** event, so you pick them from a list instead of retyping.
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.
- **One-tap action:** “Book”. Available to: Organisation Admin, Event Manager.
- **One-tap action:** “Delivered”. Available to: Organisation Admin, Event Manager, Coordinator.

### Budget and payments

**You record:** Event, Cost or income, Category, Item, Planned, Actual, Paid / received on.
- **Cost or income:** Cost / Income
- **Category:** Venue / Food / Decor / Sound and light / Marketing / Staff / Tickets / Sponsorship / Other
- **Linked to:** event, so you pick them from a list instead of retyping.
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.

### Schedule and run sheet

**You record:** Event, Start time, End time, Programme, Speaker / performer, Responsible person, Notes.
- **Linked to:** event, so you pick them from a list instead of retyping.
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.

### Highlights

Beyond simple record keeping, Event Ji includes:

- Events with budget.
- Tasks with owners and dependencies (cannot finish before the prerequisite).
- Guest list with RSVP.
- Pass numbers.
- Expected-guest limit and check-in.
- Vendor quotes with advance / balance.
- Budget vs actual.
- Run sheet.
- Client and volunteer own-record access.

---

## Alerts that tell you what needs attention

Rows are colour-coded, and an alerts screen lists everything that needs attention. It is worked out on your own device, so it works offline too.

- 🔴 **Light red**: Overdue / over budget. Task or payment past due, or actual cost exceeds budget.
- 🟠 **Orange**: Due soon. Task, vendor payment or event within the alert period.
- 🟢 **Green**: On track. Within plan and budget.

---

## Dashboard, search and reports

- **Dashboard:** the figures that matter at a glance, items that need attention, and shortcuts to every area.
- **Search:** one search box across everything you are allowed to see.
- **6 ready-made reports:**

  - Event summary
  - Budget vs actual
  - Task status
  - Guest list and RSVP
  - Vendor payments
  - Run sheet

  Choose a report and a period, view it on screen, or download it as **Excel, PDF or CSV**.

---

## Who can see and change what

*Edit* means the role can add and change records; *View* means read-only.

| Module | Organisation Admin | Event Manager | Coordinator | Finance | Volunteer / Team Member | Client |
|---|---|---|---|---|---|---|
| Events | Edit | Edit | Edit | View | View | View |
| Tasks and timeline | Edit | Edit | Edit | View | Edit | View |
| Guests and registration | Edit | Edit | Edit | View | Edit | – |
| Vendors and bookings | Edit | Edit | Edit | View | – | – |
| Budget and payments | Edit | Edit | View | Edit | – | – |
| Schedule and run sheet | Edit | Edit | Edit | View | View | View |

People can be assigned to specific branches, and then see only the records of the branches they belong to. This is checked on the device **and again** in the organisation's shared sheet, so hiding a screen is never the only protection.

---

## Works without internet

Every phone and PC keeps its own copy of your data. You can add and change records anywhere, with or without a connection. When the internet is available, the app shares changes with your organisation's **own Google Sheet**, which holds the shared copy. There is no other server and no subscription server to depend on.

If two people change the same record at the same time, the app shows both versions **side by side** and lets you choose which to keep. Nothing is overwritten silently.

---

## Signing in (no passwords to remember)

1. **The administrator sets up the organisation once.** Choose *I am the admin*, enter your mobile number, name and organisation name, and connect the organisation's own Google Sheet by pasting a small script (an in-app guide walks you through it, with a *Copy script* button). The organisation is created and an **invite code** is shown.
2. **Each team member asks for access.** Choose *I am a user*, enter your mobile number, name and the invite code, and tap *Request access*.
3. **The administrator approves** the request under *Users & roles* and gives the person one or more roles.
4. From then on the app **opens straight in**. Each approved device keeps its own secret key; the shared sheet stores only a fingerprint of it.

The administrator can approve or reject requests, change roles, disable a person who has left, sign everyone out of every device, and recover the organisation on a new phone or PC with the admin key.

---

## Backup, history and your data

- **Password-protected backups:** create an encrypted backup of everything on your device, store it wherever you like, and check that it can be restored.
- **Change history:** an audit log records who changed what, and when.
- **Your own logo and organisation name:** the administrator can set them in the app.
- **Your data is yours:** it lives on your devices and in your own Google Sheet.

---

## Where things stand today

The **Android app** and the **Windows app** are both built (27 Nov 2026) and have passed our automated checks of the screens, forms, reports and business rules, and of the permission rules in the shared sheet.

**What this means for you**

- The Android app is a ready-to-install file and the Windows app is a ready-to-run folder. Neither is in the Google Play Store or the Microsoft Store yet.
- We have not yet tried them on real devices in the field. If you would like to pilot it with your team, contact us.

---

## Frequently asked questions

**Do we need internet to use Event Ji?**  
No. Everything works offline. Internet is only needed to share changes between devices.

**Where is our data stored?**  
On each device, and in a Google Sheet that belongs to your organisation. We do not keep your data on our servers.

**Can several people use it at once?**  
Yes. Each person is approved by the administrator and given a role. Changes are shared when devices connect.

**What if someone leaves the organisation?**  
The administrator disables the account, and can sign that person out of every device.

**We have more than one branch. Can each see its own records?**  
Yes. Assign people to a branch and they see only that branch's records.

**Can I take my data out?**  
Yes. Every report can be downloaded as Excel, PDF or CSV, and encrypted backups can be created at any time.

**Is there an iPhone version?**  
Not yet. Today there are Android and Windows apps.
