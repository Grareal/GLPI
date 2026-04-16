# TODO: Implement Full "New Resguardo" Functionality with PDF/Email/QR

## Plan Breakdown (Approved)

### Step 1: ✅ Created TODO.md

### Step 2: ✅ glpi_tickets_repository.dart updated
- Signature Map, return {'ticketId': ticketId, 'code': code}.

### Step 3: Main integration - Update glpi_new_receipt_screen.dart
- Add imports: receipt_pdf_service, receipt_email_service, receipt_notification_config, qr_scanner_dialog.
- Add QR suffixIcon to _assetSearchController field → onPressed: scan → filter/select matching assets by serial/inventoryNumber.
- After createResguardo() success:
  - Build receiptData from form + user.
  - Build detailRows from selectedAssets.
  - Generate PDF.
  - Build to/cc from config + user.email.
  - Send email.
  - Update success SnackBar.

### Step 4: Test & Verify
- Run `flutter pub get` (no changes needed).
- Navigate to New Resguardo → test form/QR/submit → check GLPI + PDF + email.
- Cross-off completed steps.

**Next Action**: Proceeding to Step 3 - Update glpi_new_receipt_screen.dart (imports, QR, PDF/email).

