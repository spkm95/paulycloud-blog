---
title: "Controlling Local Administrators on Microsoft Entra-Joined Devices"
date: 2026-12-23
draft: false
description: "Use Windows LAPS and Intune Account Protection to define and maintain local Administrators group membership on Microsoft Entra joined devices."
categories:
  - "Intune Tips"
tags:
  - "Intune"
  - "Windows"
  - "Microsoft Entra ID"
  - "Local Administrators"
  - "Windows LAPS"
  - "Endpoint Privilege Management"
series:
  - "Administrative Access"
series_order: 1
---

Local administrator privileges can significantly increase the impact of compromised credentials, malicious software, or unintended changes. Controlling how administrative access is granted and maintained is therefore an important part of securing Entra-joined managed devices.

The following assumes you're working with or towards a solution where regular end-users are not granted local administrative access.

## What to Be Aware Of

1. **A solution for getting local administrative access must be in place.**
   - Temporary elevation through fx Endpoint Privilege Management (EPM) or Admin By Request.
   - Administrative access through the Microsoft Entra Joined Device Local Administrator role.
   - Avoid permanent local administrator access.
2. **The local Administrators group must only contain pre-approved accounts.**
   - Define explicitly which accounts/groups are permitted.
   - Prevent unmanaged accounts from remaining in the group.
3. **The built-in local Administrator account must be managed.**
   - Manage the account and its credentials with Windows LAPS.
   - Restrict and audit access to LAPS passwords.
4. **A recovery path for administrative access must exist.**
   - Administrative access should still be possible if the normal elevation mechanism is unavailable.
   - The recovery mechanism should not introduce permanent administrative access.

> ⚠️ **Test and verify before wide deployment.** Use a pilot device to confirm the impact on support and recovery access, validate the LAPS account and group membership, and check for conflicting policies.

With that in mind, let's have a specific look at how to explicitly define which accounts and groups are permitted in the local Administrators group.

I would propose a solution built on Microsoft Intune policies:

1. Use **Windows LAPS** to manage and rename the built-in local Administrator account.
2. Use **Account protection > Local user group membership > Add (Replace)** to define the LAPS-managed account as the target member.
3. Use **Endpoint Privilege Management** for approved administrative actions on a regular basis.

EPM is available through the Intune Suite and is also included in eligible Microsoft 365 E5 plans. Verify your tenant's licensing and provisioning before deploying it.

> 📖 [Endpoint Privilege Management — Microsoft Learn](https://learn.microsoft.com/en-us/intune/epm/overview)

## Windows LAPS

Windows Local Administrator Password Solution (Windows LAPS) is a built-in Windows feature for managing the password of a local administrator account. It automatically generates and rotates the password and can securely back it up to Microsoft Entra ID for Entra-joined devices.

In this use case, we're looking to manage the built-in Administrator account and give it a consistent name before referencing it in the Account protection policy.

This matters because the local account SID contains a device-specific portion, and the built-in Administrator account name can differ across Windows installations and languages. A single fixed name is easier to reference consistently across devices than a different account SID on each one.

For **Windows LAPS automatic account management**, the key settings for this approach are:

1. **Target account:** Built-in Administrator account.
2. **Account name:** Set the consistent name you will use in the Account protection policy.
3. **Randomize name:** Disabled, so the name does not receive a random suffix.

![Windows LAPS policy showing automatic management of the built-in Administrator account with a fixed name](laps-policy.png)

Automatic account management is supported on Windows 11 24H2 and later client versions. Configure the account's enabled state and password backup according to your recovery design, and verify both before changing group membership. A LAPS-managed password does not make a disabled account immediately usable.

> 📖 [Windows LAPS account management modes — Microsoft Learn](https://learn.microsoft.com/en-us/windows-server/identity/laps/laps-concepts-account-management-modes)
>
> 📖 [Windows LAPS CSP settings — Microsoft Learn](https://learn.microsoft.com/en-us/windows/client-management/mdm/laps-csp)

## Account Protection: Add (Replace) for the Administrators Group

The Account protection policy provides a way to enforce the desired membership of the local Administrators group across managed devices. With **Add (Replace)**, we can define the target membership and remove members outside that definition.

By default, Microsoft Entra join adds SIDs representing two Microsoft Entra roles to the local Administrators group:

- Global Administrator
- Microsoft Entra Joined Device Local Administrator

The user performing Microsoft Entra join can also be added, depending on how the device is enrolled and configured. Inspect the actual membership of a test device rather than assuming every device has the same entries.

### A Note on Entra Administrator Roles

There is a preview device setting to control whether the Global Administrator role is added as a local administrator during Microsoft Entra join:

**Microsoft Entra > Devices > Device settings > Global administrator role is added as local administrator on the device during Microsoft Entra join (Preview) > No**

![Microsoft Entra device setting with the Global Administrator local administrator option set to No](entra-setting.png)

This concerns the join process - do not assume changing it removes existing membership from devices that have already joined. Check those devices separately.

If your organization uses the Microsoft Entra Joined Device Local Administrator role for administrative access, you can retain its tenant-specific SID in the target policy.

**I would not recommend retaining this role for this design.** It applies to all Microsoft Entra joined devices, not a selected subset.

*Boot a computer in your tenant > Launch lusrmgr.msc > Look in Groups > Administrators > Note the SID and use in the target state policy below.*

*If you have not used the Entra setting to remove Global Administrators, 2 SIDs will be present.*

Existing membership can vary depending on prior device configuration, so verify which SID represents each role before using it.

> 📖 [Manage local administrators on Microsoft Entra joined devices — Microsoft Learn](https://learn.microsoft.com/en-us/entra/identity/devices/assign-local-admin)

### The Target State

The target state for this policy is simple:

- The **LAPS-managed built-in Administrator** account for local and recovery access.

To configure it:

1. In the **Microsoft Intune admin center**, go to **Endpoint security > Account protection > Create Policy**.
2. Select **Windows** and the **Local user group membership** profile.
3. Add a rule for the **Administrators** local group.
4. Set **Group and user action** to **Add (Replace)** and **User selection type** to **Manual**.
5. Add the consistent built-in Administrator account name configured by your LAPS policy.
6. Assign the policy to a pilot device group and inspect the resulting membership before expanding the deployment.

Make sure the LAPS policy has applied and the account name is correct on the device **before** applying the membership policy.

Windows blocks attempts to remove the built-in Administrator account from the local Administrators group, and Microsoft advises including that account in a Replace configuration to avoid an error.

Automatically managed LAPS accounts also have specific protections against removal.

> 📖 [LocalUsersAndGroups policy CSP — Microsoft Learn](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-localusersandgroups)
>
> 📖 [Remove local admin rights with Intune — Microsoft Learn](https://learn.microsoft.com/en-us/intune/epm/tutorial-admin-to-standard-user#phase-4-remove-local-admin-rights)

## What Happens If an Account Is Added Afterwards?

What happens if someone adds an account to the local Administrators group after the policy has applied? Will it be removed again?

I didn't know, so I tested it. I created a test user named **Test-Admin-Removal**, added it to the Administrators group, and restarted the device. The test user was removed. I observed the same result after signing out and signing back in.

![PowerShell showing the test account and LAPS account in the local Administrators group before the test](test-admin-before.png)

![Administrators group showing the LAPS account after the test](test-admin-after.png)

This is what I observed in my test environment—not a guarantee of when every device will reapply the policy. Test the behavior in your own environment and monitor the policy status.

## An Additional Remediation

To check the group on a schedule, I also created an Intune Remediations detection and remediation pair. The detection checks whether the Administrators group contains only the configured local account.

The intended remediation removes other accounts and groups directly assigned to the local Administrators group, leaving the LAPS-managed built-in Administrator account.<br>
It does not create, add, or enable that account - Windows LAPS manages it separately.

> ⚠️ **Check the configured account before deployment.** If the account exists but is not a direct member of Administrators, the remediation stops without changing group membership. If the account is missing, the script removes all direct members and then reports failure. This can leave Administrators empty and remove recovery access.

Neither script adds, creates, enables, or password-resets the account.<br>
Set `$accountName` in both scripts to the local account name configured by Windows LAPS.<br>
Run them in the **SYSTEM** context and in **64-bit PowerShell**.<br>
Detection checks membership only, so a disabled account may still be reported as compliant - validate the recovery path separately.

> 📖 [Detect-LocalAdministrators.ps1 — GitHub](https://github.com/spkm95/paulycloud-public/blob/main/windows/remediations/Local%20Administrators%20Baseline/Detect-LocalAdministrators.ps1)
>
> 📖 [Remediate-LocalAdministrators.ps1 — GitHub](https://github.com/spkm95/paulycloud-public/blob/main/windows/remediations/Local%20Administrators%20Baseline/Remediate-LocalAdministrators.ps1)

<details>
<summary>View detection script</summary>

```powershell
<#
.SYNOPSIS
    Detects whether Administrators contains only the configured local account.

.DESCRIPTION
    Finds the local account by its configured name and checks direct membership
    by SID. Does not change membership or the account's enabled state.

    Exit 0 = Only the configured local account is a direct member
    Exit 1 = Non-compliant or detection failed, including a missing account

.NOTES
    Run this script using the logged-on credentials: No (SYSTEM)
    Run script in 64-bit PowerShell: Yes
#>

$accountName = 'PaulycloudLAPSAdmin'

try {
    $account = Get-LocalUser -ErrorAction Stop | Where-Object { $_.Name -eq $accountName }
    if ($null -eq $account) {
        throw "Local account '$accountName' was not found."
    }

    $group = Get-LocalGroup -SID 'S-1-5-32-544' -ErrorAction Stop
    $members = @(Get-LocalGroupMember -SID $group.SID -ErrorAction Stop)

    if ($members.Count -eq 1 -and $members[0].SID.Value -eq $account.SID.Value) {
        Write-Output "Compliant: Administrators contains only local account '$accountName'."
        exit 0
    }

    Write-Output "Non-compliant: Administrators must contain only local account '$accountName'."
    exit 1
}
catch {
    Write-Output "Detection failed: $($_.Exception.Message)"
    exit 1
}
```

</details>

<details>
<summary>View remediation script - read the warning above first</summary>

```powershell
<#
.SYNOPSIS
    Enforces an exclusive local Administrators membership baseline.

.DESCRIPTION
    Finds the configured local account by name and removes all other direct
    members by SID.
    Does not add members, create or enable accounts, or change passwords.
    If the account exists but is not a member, stops without changes.
    If the account is missing, removes all members and reports failure.
    WARNING: This can leave Administrators empty and remove recovery access.

    Exit 0 = Verified that only the configured local account is a direct member
    Exit 1 = Remediation failed, including a missing account

.NOTES
    Run this script using the logged-on credentials: No (SYSTEM)
    Run script in 64-bit PowerShell: Yes
#>

$accountName = 'PaulycloudLAPSAdmin'

try {
    $account = Get-LocalUser -ErrorAction Stop | Where-Object { $_.Name -eq $accountName }
    $group = Get-LocalGroup -SID 'S-1-5-32-544' -ErrorAction Stop
    $members = @(Get-LocalGroupMember -SID $group.SID -ErrorAction Stop)

    if ($null -ne $account -and $account.SID.Value -notin @($members | ForEach-Object { $_.SID.Value })) {
        throw "Local account '$accountName' is not a direct Administrators member. No members were added or removed."
    }

    if ($null -eq $account) {
        Write-Output "WARNING: Local account '$accountName' is missing. Removing all Administrators members."
    }

    foreach ($member in $members) {
        if ($null -ne $account -and $member.SID.Value -eq $account.SID.Value) {
            continue
        }

        Remove-LocalGroupMember -SID $group.SID -Member $member.SID -ErrorAction Stop
        Write-Output "Removed Administrators member with SID '$($member.SID.Value)'."
    }

    $members = @(Get-LocalGroupMember -SID $group.SID -ErrorAction Stop)
    if ($null -eq $account) {
        throw "Local account '$accountName' was not found. Administrators has $($members.Count) remaining member(s)."
    }

    if ($members.Count -ne 1 -or $members[0].SID.Value -ne $account.SID.Value) {
        throw "Administrators membership does not match the baseline after remediation."
    }

    Write-Output "Remediation successful: Administrators contains only local account '$accountName'."
    exit 0
}
catch {
    Write-Output "Remediation failed: $($_.Exception.Message)"
    exit 1
}
```

</details>

## What's Next: Endpoint Privilege Management

The third step is to use Endpoint Privilege Management (EPM) for approved administrative actions. Designing and testing EPM rulesets before removing local administrator access is a subject of its own. I may write a separate post about how to build those rulesets and prepare users for the transition.

## In Summary

The goal is to keep local administrator access controlled: use a LAPS-managed built-in account for recovery, define the intended Administrators membership with Intune, and provide approved elevation for day-to-day tasks.

Test each part on a pilot device, including password retrieval and recovery. If you also use a remediation, review its behavior and risks separately rather than assuming it is a replacement for a tested recovery process.
