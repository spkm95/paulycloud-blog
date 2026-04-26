---
title: "Passkey (iOS/Android) Registration Issue"
date: 2025-05-20
draft: false
description: "Why Conditional Access App Protection Policies block passkey registration in Microsoft Authenticator on BYOD iOS and Android devices — and what you can do about it."
tags: ["Passkeys", "iOS", "Android", "Microsoft Authenticator", "Entra ID", "Conditional Access", "BYOD", "App Protection Policy", "MAM"]
categories: ["Authentication"]
showHero: true
heroStyle: "big"
---

It is essential for some organizations to support BYOD for the iOS and Android platforms.

This is most easily done while protecting data by utilizing **Mobile Application Management (MAM)**, **App Protection Policies (APP)**, and **Conditional Access policies** to enforce it.

Along with this, we are all in the eternal search for features which provide more security and a better user experience along the way. Such unicorn features are few and far between, as more security usually means impacting the end-user experience in some way.

But one such feature is the ability to use **passkeys** for iOS and Android devices in the **Microsoft Authenticator** — a device-bound passkey that greatly enhances security, makes the login experience smoother, and reduces the need for passwords.

**But there is an issue.**

## The Registration Flow

The current registration flow for the Passkey is as follows:

1. Open the Authenticator app and setup your account
2. Create a Passkey
3. Authenticate towards Microsoft Entra ID
4. Start utilizing your Passkey 🎉

> 📖 [Register passkeys in Authenticator on Android or iOS devices](https://learn.microsoft.com/en-us/entra/identity/authentication/how-to-register-passkey-authenticator)

But the authentication requires a login from the Authenticator — an app that can **never** be protected by an App Protection Policy, as it brokers the app-based Conditional Access policies on both iOS and Android.

> 📖 [Use app-based Conditional Access policies with Intune](https://learn.microsoft.com/en-us/intune/device-security/conditional-access-integration/app-based-policies)

This has the unfortunate result of **blocking the device from registering the Passkey**.

![Screenshot showing passkey registration blocked by Conditional Access App Protection Policy in Microsoft Authenticator on a BYOD device](img1.png)

## The Obvious Solution

The obvious solution to this would be to exclude the Microsoft Authenticator App from the Conditional Access policy on iOS and Android devices, but...

**First-party apps cannot be individually excluded when targeting "All cloud apps" in a Conditional Access policy.**

![Screenshot of the Entra admin center showing that first-party Microsoft apps cannot be excluded from Conditional Access policy targets](img2.png)

## Is There a Workaround?

Is there a way to exclude the application anyway?

Yes, there is. But... it requires the device to be **managed**. Then you would be able to use the device filters to exclude the application. But that makes the whole point of BYOD void.

## Conclusion

Let's hope that Microsoft excludes the Authenticator App in the same way that they're excluding the Microsoft Authenticator Broker.

But in the meantime, if you want to use BYOD devices with Passkeys for a Phishing Resistant MFA option, the choice is either to:

**Option A:** Create a CA policy which includes the client apps you want to protect, in which you automatically exclude the Microsoft Authenticator App.

> ⚠️ This is not a great solution. As it will prevent the block of all apps not specifically assigned an APP or previously approved and excluded by IT.

**Option B:** Simply not use Passkeys for BYOD on iOS or Android...

If you have stumbled upon a different solution, please let me know! 🙂

If I myself stumble upon a solution or something happens which allows for the exclusion of the Microsoft Authenticator App and allows the enforcement of an APP on all client apps on iOS and Android, I will make sure to update this article.

---

**Update 27 May 2025:** Have a look at this article by Microsoft, linked in the comments of my original post by Rojan Koc: [Users who can't register passkeys because of Conditional Access grant controls](https://learn.microsoft.com/en-us/entra/identity/authentication/how-to-support-authenticator-passkey#users-who-cant-register-passkeys-because-of-require-approved-client-app-or-require-app-protection-policy-conditional-access-grant-controls)
