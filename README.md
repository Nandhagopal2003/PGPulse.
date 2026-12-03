# PGPulse

## Run the local demo

```powershell
flutter pub get
flutter run
```

### Warden invitation and registration

1. On the welcome screen, choose **Try a demo**, then choose the demo **Owner** (Ramesh).
2. Open **Profile** → **Add Warden**. Enter the Warden's full name, email and mobile number, choose an assigned PG, then save the invitation.
3. Log out. On the welcome screen, open the sign-up screen and choose **Warden? Register with an invitation**.
4. Enter the same invited email and mobile number, set a password, choose **Sign up**, and verify with the local demo code **123456**. A matching invitation registers the account and opens the Warden dashboard.
5. Log out from the Warden **Profile** tab. Log back in with the Warden email and password; the phone number is not needed for this email/password login.
6. To verify the Owner's view, log out and choose the demo **Owner** from **Try a demo** again. Open **Profile** → **Wardens** and confirm the invitation now shows **Registered**.

The demo has no backend and sends no SMS. Invitations, accounts, PG assignments, and sessions are stored on the current device using local preferences. A second phone cannot share or sync these accounts. Use **Reset demo data** in the Owner profile to clear local demo records.

