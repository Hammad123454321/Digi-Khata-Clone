import 'package:flutter/material.dart';

/// App Localizations for Urdu and English
class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const List<Locale> supportedLocales = [
    Locale('en', ''),
    Locale('ur', ''),
    Locale('ar', ''),
  ];

  // Translations map
  static const Map<String, Map<String, String>> _localizedValues = {
    'en': {
      'app_name': 'Enshaal Khata',
      'login': 'Login',
      'phone': 'Phone',
      'enter_mobile_number': 'Enter Mobile Number',
      'enter_email_address': 'Enter Email Address',
      'please_wait': 'Please Wait',
      'language_not_available': 'Language not available',
      'select_your_language': 'Select Your Language',
      'language_policy_notice': 'Language policy notice',
      'send_otp': 'Send OTP',
      'verify_otp': 'Verify OTP',
      'verifying': 'Verifying',
      'enter_login_pin': 'Enter Login PIN',
      'forgot_pin': 'Forgot PIN?',
      'forgot_pin_message':
          'To reset your PIN, sign out and sign in again with the code sent to your email.',
      'use_biometric': 'Use Biometric',
      'dashboard': 'Dashboard',
      'cash_feature': 'Cash',
      'stock': 'Stock',
      'invoices': 'Invoices',
      'customers': 'Customers',
      'suppliers': 'Suppliers',
      'expenses': 'Expenses',
      'staff': 'Staff',
      'banks': 'Banks',
      'reports': 'Reports',
      'report': 'Report',
      'set_date': 'Set Date',
      'sms': 'SMS',
      'entries': 'Entries',
      'entry_detail': 'Entry Detail',
      'running_balance': 'Running Balance',
      'search': 'Search',
      'filter_all': 'All',
      'filter_today': 'Today',
      'filter_this_month': 'This month',
      'filter_last_two_months': 'Last 2 months',
      'filter_this_year': 'This year',
      'filter_custom_range': 'Custom range',
      'search_customers': 'Search customers',
      'you_gave': 'You Gave',
      'you_got': 'You Got',
      'you_will_get': 'You will get',
      'you_will_give': 'You will give',
      'settled_up': 'Settled',
      'this_device': 'This device',
      'role_owner': 'Owner',
      'role_manager': 'Manager',
      'access_none': 'No access',
      'access_view': 'View',
      'access_edit': 'Edit',
      'access_manage': 'Manage',
      'area': 'Area',
      'city': 'City',
      'access_title': 'Access',
      'no_permission_section': 'You do not have permission to open this section.',
      'no_backups_found': 'No completed backups found.',
      'restore_backup': 'Restore backup',
      'restore_backup_confirm': 'This replaces the business data on this device with the selected backup. Continue?',
      'select_backup': 'Select backup',
      'restore_backup_subtitle': 'Restore business data from a saved backup',
      'customer_access_restricted': 'Your role does not include customers.',
      'supplier_access_restricted': 'Your role does not include suppliers.',
      'bank_access_restricted': 'Your role does not include banks.',
      'setting_pin': 'Setting PIN...',
      'no_modules_for_role': 'No modules are available for your role.',
      'team_access': 'Team access',
      'no_active_stock_alerts': 'No active stock alerts',
      'stock_alerts': 'Stock alerts',
      'stock_alert_resolved': 'Stock alert resolved',
      'alerts': 'Alerts',
      'reminder_sms_sent': 'Reminder SMS sent',
      'phone_number_missing': 'Phone number is missing',
      'unable_to_open_whatsapp': 'Unable to open WhatsApp',
      'send_sms': 'Send SMS',
      'delete_item_title': 'Delete {item}?',
      'category_grocery': 'Kirana/Grocery',
      'category_textile': 'Textile/Fashion',
      'category_medical': 'Medical',
      'category_electronics': 'Electronics',
      'category_mobile': 'Mobile',
      'category_automobile': 'Automobile',
      'category_sports': 'Sports',
      'category_kids': 'Kids/Toys',
      'category_hardware': 'Hardware/Tools',
      'option_others': 'Others',
      'type_retail': 'Retailer/Shop',
      'type_wholesale': 'Wholesaler',
      'type_distributor': 'Distributor',
      'type_manufacturer': 'Manufacturer',
      'type_services': 'Services',
      'edit_payment': 'Edit payment',
      'delete_customer': 'Delete customer',
      'delete_customer_confirm':
          'Are you sure you want to delete {name}? This action cannot be undone.',
      'deleting_customer': 'Deleting customer...',
      'customer_deleted_successfully': 'Customer deleted successfully',
      'failed_to_delete_customer': 'Failed to delete customer',
      'customer_name_exists': 'Customer name already exists',
      'feature_coming_soon': 'Feature coming soon',
      'add': 'Add',
      'create': 'Create',
      'save': 'Save',
      'cancel': 'Cancel',
      'delete': 'Delete',
      'edit': 'Edit',
      'name': 'Name',
      'amount': 'Amount',
      'date': 'Date',
      'description': 'Description',
      'total': 'Total',
      'balance': 'Balance',
      'hide_balance': 'Hide Balance',
      'show_balance': 'Show Balance',
      'no_data': 'No data available',
      'loading': 'Loading...',
      'error': 'Error',
      'request_timed_out': 'Request timed out. Please try again.',
      'something_went_wrong': 'Something went wrong',
      'success': 'Success',
      'invoice_created': 'Invoice created',
      'invoice_updated': 'Invoice updated',
      'invoice_deleted': 'Invoice deleted',
      'payment_updated': 'Payment updated',
      'payment_deleted': 'Payment deleted',
      'reminder_created': 'Reminder saved',
      'backup_share_subject': 'Enshaal Khata backup',
      'share': 'Share',
      'whatsapp': 'WhatsApp',
      'invoice': 'Invoice',
      'invoice_number': 'Invoice Number',
      'invoice_type': 'Invoice Type',
      'cash': 'Cash',
      'credit': 'Credit',
      'paid': 'Paid',
      'due': 'Due',
      'reminders': 'Reminders',
      'devices': 'Devices',
      'settings': 'Settings',
      'logout': 'Logout',
      'welcome_back': 'Welcome Back!',
      'welcome_to_enshaal_khata': 'Welcome to Enshaal Khata',
      'manage_business': 'Manage your business accounts efficiently',
      'manage_business_easily': 'Manage your business accounts easily',
      'get_started': 'Get Started',
      'otp_info': 'We will send you a 6-digit OTP to verify your phone number',
      'otp_sent_successfully': 'OTP sent successfully',
      'resend_otp': 'Resend OTP',
      'resend_in': 'Resend in',
      'seconds': 'seconds',
      'enter_verification_code': 'Enter Verification Code',
      'we_sent_code_to': 'We sent a 6-digit code to',
      'verification_code': 'Verification Code',
      'didnt_receive_code': 'Didn\'t receive the code?',
      'todays_summary': 'Today\'s Summary',
      'cash_balance': 'Cash Balance',
      'todays_sales': 'Today\'s Sales',
      'quick_actions': 'Quick Actions',
      'home': 'Home',
      'more': 'More',
      'sale': 'Sale',
      'money': 'Money',
      'bill': 'Bill',
      'overview': 'Overview',
      'total_sales': 'Total Sales',
      'cash_in': 'Cash In',
      'cash_out': 'Cash Out',
      'in_label': 'In',
      'out_label': 'Out',
      'synced': 'Synced',
      'pending': 'Pending',
      'failed': 'Failed',
      'offline': 'Offline',
      'online': 'Online',
      'sync_status': 'Sync Status',
      'sync_now': 'Sync Now',
      'retry_failed': 'Retry Failed',
      'offline_data_may_be_incomplete': 'Offline data may be incomplete.',
      'online_required': 'Internet connection required.',
      'management': 'Management',
      'item': 'Item',
      'transaction': 'Transaction',
      'type': 'Type',
      'optional': 'Optional',
      'source': 'Source',
      'remarks': 'Remarks',
      'failed_to_load_data': 'Failed to load data',
      'retry': 'Retry',
      'todays_balance': "Today's Balance",
      'start_by_adding_cash_transaction':
          'Start by adding your first cash transaction',
      'transaction_type': 'Transaction Type',
      'transaction_created_successfully': 'Transaction created successfully',
      'additional_notes': 'Additional notes',
      'example_sales_purchase': 'e.g., Sales, Purchase',
      'add_first_customer': 'Add your first customer to get started',
      'switch_business': 'Switch Business',
      'create_new_business': 'Create New Business',
      'select_business': 'Select Business',
      'date_range': 'Date Range',
      'sales_report': 'Sales Report',
      'cash_flow_report': 'Cash Flow Report',
      'expense_report': 'Expense Report',
      'stock_report': 'Stock Report',
      'profit_loss_report': 'Profit & Loss Report',
      'refresh': 'Refresh',
      'filter': 'Filter',
      'add_transaction': 'Add Transaction',
      'add_customer': 'Add Customer',
      'add_customers': 'Add Customers',
      'add_entries_maintain_khata': 'Add entries, maintain khata',
      'send_payment_reminders': 'Send payment reminders',
      'create_invoice': 'Create Invoice',
      'no_invoices': 'No Invoices',
      'no_customers': 'No Customers',
      'no_transactions': 'No Transactions',
      'mark_resolved': 'Mark Resolved',
      'resolved': 'Resolved',
      'overdue': 'Overdue',
      'khata': 'Khata',
      'business': 'Business',
      'create_business': 'Create Business',
      'business_label': 'business',
      'set_up_digi_khata': 'Set up Enshaal Khata',
      'finish': 'Finish',
      'next': 'Next',
      'start': 'Start',
      'owner_name': 'Owner Name',
      'owner_name_hint': 'Enter owner name',
      'business_name_hint': 'Enter business name',
      'business_category_question':
          'What category does your business fall under?',
      'enter_business_category': 'Enter business category',
      'select_business_category': 'Please select a business category',
      'business_type_question': 'What type of business is this?',
      'enter_business_type': 'Enter business type',
      'enter_business_type_error': 'Please enter business type',
      'business_address': 'Business Address',
      'google_location': 'Google Location',
      'location_not_available': 'Location not available',
      'address_line_hint': 'Enter address line',
      'area_hint': 'Enter area',
      'city_hint': 'Enter city',
      'congratulations': 'Congratulations!',
      'business_ready': '{business} is ready!',
      'language': 'Language',
      'language_settings': 'Language Settings',
      'select_language': 'Select Language',
      'english': 'English',
      'urdu': 'Urdu',
      'arabic': 'Arabic',
      'business_name': 'Business Name',
      'email_optional': 'Email (optional)',
      'address_optional': 'Address (optional)',
      'business_type': 'Business Type',
      'custom_business_type': 'Custom Business Type',
      'language_preference': 'Language Preference',
      'max_devices': 'Max Devices',
      'creating': 'Creating...',
      'please_enter_custom_business_type': 'Please enter custom business type',
      'retail_shop': 'Retail Shop',
      'wholesale': 'Wholesale',
      'services': 'Services',
      'manufacturing': 'Manufacturing',
      'restaurant_food': 'Restaurant/Food',
      'other': 'Other',
      'stock_management': 'Stock Management',
      'add_stock_item': 'Add Stock Item',
      'stock_item_created_successfully': 'Stock item created successfully',
      'edit_stock_item': 'Edit item',
      'profile_and_business': 'Profile and business',
      'your_name': 'Your name',
      'name_saved': 'Name saved',
      'not_set': 'Not set',
      'business_details': 'Business details',
      'business_details_saved': 'Business details saved',
      'business_phone_fixed': 'The business phone number cannot be changed.',
      'time_zone': 'Time zone',
      'time_zone_help': 'Decides when the business day starts and ends in reports.',
      'stock_item_updated': 'Item saved',
      'stock_quantity_edit_hint': 'To change the quantity, use Stock In or Stock Out so the change stays in the history.',
      'item_name': 'Item Name',
      'enter_item_name': 'Enter item name',
      'sku_optional': 'SKU (Optional)',
      'sku_code': 'SKU code',
      'barcode_optional': 'Barcode (Optional)',
      'barcode': 'Barcode',
      'purchase_price': 'Purchase Price',
      'sale_price': 'Sale Price',
      'unit': 'Unit',
      'pieces': 'Pieces (pcs)',
      'kilogram': 'Kilogram (kg)',
      'liter': 'Liter',
      'meter': 'Meter',
      'box': 'Box',
      'pack': 'Pack',
      'opening_stock': 'Opening Stock',
      'min_stock_threshold_optional': 'Min Stock Threshold (Optional)',
      'alert_when_stock_below': 'Alert when stock is below this',
      'description_optional': 'Description (Optional)',
      'item_description': 'Item description',
      'create_item': 'Create Item',
      'no_stock_items': 'No Stock Items',
      'start_by_adding_stock_item': 'Start by adding your first stock item',
      'low_stock': 'Low Stock',
      'stock_value': 'Stock Value',
      'stock_in': 'Stock In',
      'stock_out': 'Stock Out',
      'stock_in_success': 'Stock added successfully',
      'stock_out_success': 'Stock removed successfully',
      'confirm_stock_removal': 'Confirm Stock Removal',
      'remove': 'Remove',
      'remove_stock': 'Remove Stock',
      'add_stock': 'Add Stock',
      'unit_price': 'Unit Price',
      'purchase_price_per_unit': 'Purchase price per unit',
      'sale_price_per_unit': 'Sale price per unit',
      'quantity': 'Quantity',
      'enter_quantity': 'Enter quantity',
      'remarks_optional': 'Remarks (Optional)',
      'required': 'is required',
      'enter_amount': 'Enter amount',
      'create_first_invoice': 'Create your first invoice to get started',
      'share_invoice': 'Share Invoice',
      'other_apps': 'Other Apps',
      'total_amount': 'Total Amount',
      'filter_invoices': 'Filter Invoices',
      'start_date': 'Start Date',
      'end_date': 'End Date',
      'select_date': 'Select date',
      'all': 'All',
      'apply': 'Apply',
      'error_sharing_invoice': 'Error sharing invoice',
      'whatsapp_opened_attach_pdf':
          'WhatsApp opened. Please attach the PDF file manually.',
      'customer': 'Customer',
      'customer_name': 'Customer Name',
      'customer_created_successfully': 'Customer created successfully',
      'save_customer': 'Save Customer',
      'customer_required': 'Customer is required for all invoices',
      'select_customer': 'Select Customer',
      'search_customer': 'Search customer...',
      'no_customers_found': 'No customers found',
      'no_results_found': 'No results found',
      'select_from_stock': 'Select from Stock',
      'select_stock_item': 'Select Stock Item',
      'no_stock_items_available':
          'No stock items available. Enter item details manually.',
      'or': 'OR',
      'price': 'Price',
      'supplier': 'Supplier',
      'supplier_name': 'Supplier Name',
      'add_supplier': 'Add Supplier',
      'add_suppliers': 'Add Suppliers',
      'add_first_supplier': 'Add your first supplier to get started',
      'supplier_created_successfully': 'Supplier created successfully',
      'save_supplier': 'Save Supplier',
      'no_suppliers': 'No Suppliers',
      'tax_amount': 'Tax Amount',
      'discount_amount': 'Discount Amount',
      'manual_amount': 'Manual Amount',
      'manual_amount_required': 'Please enter a manual amount',
      'manual_mode_items_ignored':
          'Items added will be ignored in manual amount mode.',
      'items': 'Items',
      'add_item': 'Add Item',
      'no_items_added': 'No items added. Click "Add Item" to add items.',
      'please_add_item': 'Please add at least one item to the invoice',
      'please_fill_required_fields':
          'Please fill in all required fields correctly',
      'item_name_required': 'Item name is required',
      'valid_quantity_required': 'Valid quantity required',
      'valid_price_required': 'Valid price required',
      'select_from_stock_optional': 'Select from Stock (Optional)',
      'or_enter_manually_below': 'Or enter manually below',
      'enter_manually': 'Enter manually',
      'insufficient_stock': 'Insufficient stock. Available',
      'cannot_add_item_insufficient_stock':
          'Cannot add item: Insufficient stock available',
      'failed_to_add_item': 'Failed to add item',
      'remove_item_confirm':
          'Are you sure you want to remove "{item}" from this invoice?',
      'subtotal': 'Subtotal',
      'error_loading_pdf': 'Error loading PDF',
      'failed_to_load_transactions': 'Failed to load transactions',
      'payment_recorded_successfully': 'Payment recorded successfully',
      'failed_to_record_payment': 'Failed to record payment',
      'current_balance': 'Current Balance',
      'outstanding_dues': 'Outstanding Dues',
      'no_transactions_yet': 'No transactions yet',
      'credit_invoice': 'Credit Invoice',
      'payment_received': 'Payment Received',
      'record_payment': 'Record Payment',
      'link_to_invoice_optional': 'Link to Invoice (Optional)',
      'select_invoice_or_general': 'Select invoice or leave as general payment',
      'select_invoice_helper':
          'Select an invoice to link this payment, or leave empty for general payment',
      'general_payment': 'General Payment (Not linked to invoice)',
      'unpaid': 'Unpaid',
      'enter_payment_amount': 'Enter payment amount',
      'please_enter_payment_amount': 'Please enter a payment amount',
      'please_enter_valid_amount': 'Please enter a valid amount greater than 0',
      'record': 'Record',
      'no_route_for': 'No route for {route}',
      'phone_hint': '03XX XXXXXXX',
      'otp': 'OTP',
      'otp_hint': '123456',
      'bank_accounts': 'Bank Accounts',
      'add_bank_account': 'Add Bank Account',
      'total_bank_balance': 'Total Bank Balance',
      'transfer': 'Transfer',
      'cash_to_bank': 'Cash to Bank',
      'bank_to_cash': 'Bank to Cash',
      'select_bank_account': 'Select bank account',
      'transfer_completed': 'Transfer completed successfully',
      'add_bank': 'Add Bank',
      'add_banks': 'Add Banks',
      'manage_bank_balance': 'Manage bank balance',
      'bank_account_created_successfully': 'Bank account created successfully',
      'bank_name': 'Bank Name',
      'bank_name_hint': 'ABC Bank',
      'account_number': 'Account Number',
      'account_number_hint': '1234567890',
      'account_holder_name_optional': 'Account Holder Name (optional)',
      'account_holder_name_hint': 'John Doe',
      'branch_optional': 'Branch (optional)',
      'branch_hint': 'Main Branch',
      'ifsc_code_optional': 'IBAN (optional)',
      'ifsc_code_hint': 'PK36SCBL0000001123456702',
      'account_type': 'Account Type',
      'savings': 'Savings',
      'current': 'Current',
      'opening_balance': 'Opening Balance',
      'add_account': 'Add Account',
      'revoke_device': 'Revoke Device',
      'revoke_device_confirmation':
          'Are you sure you want to revoke this device? It will no longer be able to access this business account.',
      'revoke': 'Revoke',
      'device_revoked_successfully': 'Device revoked successfully',
      'failed_to_revoke_device': 'Failed to revoke device: {error}',
      'paired_devices': 'Paired Devices',
      'add_expense': 'Add Expense',
      'expense_created_successfully': 'Expense created successfully',
      'create_category': 'Create Category',
      'expense_category': 'Expense Category',
      'payment_mode': 'Payment Mode',
      'bank': 'Bank',
      'create_expense_category': 'Create Expense Category',
      'category_name': 'Category Name',
      'category_name_hint': 'e.g., Office Supplies, Travel, Utilities',
      'category_description_hint': 'Additional details about this category',
      'category_created_successfully': 'Category created successfully',
      'security': 'Security',
      'appearance': 'Appearance',
      'data_management': 'Data Management',
      'about': 'About',
      'legal': 'Legal',
      'app_lock': 'App Lock',
      'require_pin_to_unlock': 'Require PIN to unlock app',
      'biometric_authentication': 'Biometric Authentication',
      'use_fingerprint_or_face_id': 'Use fingerprint or face ID',
      'theme': 'Theme',
      'system': 'System',
      'light': 'Light',
      'dark': 'Dark',
      'currency': 'Currency',
      'clear_cache': 'Clear Cache',
      'clear_cached_data_and_images': 'Clear cached data and images',
      'export_data': 'Export Data',
      'export_business_data': 'Export your business data',
      'app_version': 'App Version',
      'privacy_policy': 'Privacy Policy',
      'terms_of_service': 'Terms of Service',
      'logout_confirm_message': 'Are you sure you want to logout?',
      'app_lock_enabled': 'App lock enabled',
      'app_lock_disabled': 'App lock disabled',
      'enter_pin_to_disable_app_lock': 'Enter PIN to disable app lock',
      'biometric_not_available':
          'Biometric authentication not available on this device',
      'enable_biometric_authentication': 'Enable biometric authentication',
      'set_pin': 'Set PIN',
      'enter_pin': 'Enter 4-digit PIN',
      'pin_hint': '0000',
      'confirm_pin': 'Confirm PIN',
      'pins_do_not_match': 'PINs do not match',
      'incorrect_pin': 'Incorrect PIN',
      'add_bank_account_to_pay_by_bank': 'Add a bank account to pay by bank',
      'walk_in_customer': 'Walk-in customer',
      'update_available_title': 'Update available',
      'update_available_body': 'Version {version} is ready to install.',
      'update_required_title': 'Update required',
      'update_required_body': 'This version is no longer supported. Update to version {version} to keep using the app.',
      'update_later': 'Later',
      'update_downloading': 'Downloading update… {percent}%',
      'update_failed': 'The update could not be downloaded. Check your connection and try again.',
      'update_install_hint': 'Android will ask you to confirm. The first time, allow installs from Enshaal Khata.',
      'web_update_title': 'New version available',
      'web_update_body': 'Reload to start using the latest version.',
      'reload': 'Reload',
      'ios_install_title': 'Install on your iPhone',
      'ios_install_body': 'In Safari, tap Share (inside the ⋯ menu on newer iPhones), then Add to Home Screen.',
      'got_it': 'Got it',
      'customer_required_for_credit': 'Choose a customer for a credit sale',
      'pin_locked_wait': 'Too many wrong PINs. Try again in {seconds} seconds.',
      'not_enough_cash': 'Not enough cash in hand',
      'cash_will_go_negative':
          'Cash in hand is {balance}. Paying {amount} in cash leaves {after}. Record it anyway?',
      'record_anyway': 'Record anyway',
      'net_sales': 'Net sales',
      'edit_customer': 'Edit customer',
      'edit_supplier': 'Edit supplier',
      'delete_supplier': 'Delete supplier',
      'delete_contact_confirm':
          'Delete {name}? Their history is kept and you can restore them later.',
      'settle_balance_before_delete':
          'Settle the balance with {name} before deleting.',
      'sync_before_edit':
          'This entry is still saved only on this phone. Sync first, then edit it.',
      'archived': 'Deleted',
      'restore': 'Restore',
      'show_deleted': 'Show deleted',
      'restored': 'Restored',
      'no_deleted_contacts': 'No deleted contacts. A contact you delete appears here and can be restored.',
      'syncing_before_sign_out': 'Saving your changes to the server...',
      'unsynced_changes_will_be_lost':
          '{count} changes on this device have not reached the server. Signing out deletes them.',
      'sign_out_anyway': 'Sign out anyway',
      'stock_value_at_cost': 'Stock value at cost',
      'at_sale_price': 'At sale price',
      'expected_margin': 'Expected margin',
      'staff_salaries': 'Staff salaries',
      'cash_sales': 'Cash sales',
      'credit_sales': 'Credit sales',
      'discounts_given': 'Discounts given',
      'tax_collected_not_income': 'Tax collected (not income)',
      'profit_needs_connection':
          'Profit needs the cost of goods sold and salaries, which load when you are online.',
      'set': 'Set',
      'verify': 'Verify',
      'language_updated': 'Language updated',
      'theme_updated': 'Theme updated',
      'currency_updated': 'Currency updated. App logo will reflect the change.',
      'clear_cache_message':
          'This will clear all cached data. You will need to sync again. Continue?',
      'cache_cleared_successfully': 'Cache cleared successfully',
      'data_export_coming_soon': 'Data export feature coming soon',
      'clear': 'Clear',
      'add_staff': 'Add Staff',
      'staff_member_created_successfully': 'Staff member created successfully',
      'role': 'Role',
      'record_salary': 'Record Salary',
      'salary_recorded_successfully': 'Salary recorded successfully',
      'select_staff': 'Select staff member',
      'purchase_recorded_successfully': 'Purchase recorded successfully',
      'record_purchase': 'Record Purchase',
      'record_purchase_for': 'Record Purchase - {supplier}',
      'purchase_amount': 'Purchase Amount',
      'manage_purchases': 'Manage purchases',
      'resolve_sync_conflicts': 'Resolve Sync Conflicts',
      'all_conflicts_resolved_successfully':
          'All conflicts resolved successfully',
      'this_field': 'This field',
      'field_is_required': '{field} is required',
      'invalid_phone_number_format': 'Invalid phone number format',
      'phone_digits_only': 'Phone number must contain only digits',
      'otp_required': 'OTP is required',
      'otp_must_be_6_digits': 'OTP must be 6 digits',
      'otp_digits_only': 'OTP must contain only digits',
      'pin_required': 'PIN is required',
      'pin_must_be_4_digits': 'PIN must be 4 digits',
      'pin_digits_only': 'PIN must contain only digits',
      'email_required': 'Email is required',
      'invalid_email_address': 'Please enter a valid email address',
      'amount_required': 'Amount is required',
      'invalid_amount': 'Please enter a valid amount',
      'amount_must_be_greater_than_zero': 'Amount must be greater than 0',
      'quantity_required': 'Quantity is required',
      'invalid_quantity': 'Please enter a valid quantity',
      'quantity_must_be_greater_than_zero': 'Quantity must be greater than 0',
      'field_must_be_at_least': '{field} must be at least {min} characters',
      'field_must_be_at_most': '{field} must be at most {max} characters',
      'field_cannot_be_negative': '{field} cannot be negative',
      'no_bank_accounts': 'No Bank Accounts',
      'add_first_bank_account': 'Add your first bank account',
      'no_devices': 'No Devices',
      'unknown_device': 'Unknown Device',
      'sign_in_to_add_device':
          'Sign in with your email on another phone to add it here.',
      'active': 'Active',
      'inactive': 'Inactive',
      'last_sync': 'Last sync',
      'no_categories_available': 'No categories available.',
      'no_expenses': 'No Expenses',
      'start_tracking_expenses': 'Start tracking your business expenses',
      'expense': 'Expense',
      'items_optional': 'Items (Optional)',
      'no_items_added_for_purchase':
          'No items added. You can add items or just record the total amount.',
      'failed_to_record_purchase': 'Failed to record purchase',
      'current_stock': 'Current Stock',
      'from': 'from',
      'purchase': 'Purchase',
      'payment_made': 'Payment Made',
      'no_staff_members': 'No Staff Members',
      'add_first_staff_member': 'Add your first staff member',
      'staff_name': 'Staff Name',
      'name_hint': 'Full name',
      'role_optional': 'Role (optional)',
      'role_hint': 'Manager, Salesperson, etc.',
      'phone_optional': 'Phone (optional)',
      'email': 'Email',
      'email_hint': 'Email address',
      'address_hint': 'Street, area, city',
      'supplier_name_hint': 'Supplier name',
      'customer_name_hint': 'Customer name',
      'sync_conflicts_detected': 'Sync Conflicts Detected',
      'sync_conflicts_description':
          'The server has newer versions of these items. Choose which version to keep for each conflict.',
      'no_conflicts_to_resolve': 'No conflicts to resolve',
      'resolve_all_conflicts': 'Resolve All Conflicts',
      'failed_to_resolve_conflicts': 'Failed to resolve conflicts: {error}',
      'id_label': 'ID: {id}',
      'server_version': 'Server Version',
      'your_version': 'Your Version',
      'updated': 'Updated',
      'closing_balance': 'Closing Balance',
      'total_inflow': 'Total Inflow',
      'total_outflow': 'Total Outflow',
      'net_cash_flow': 'Net Cash Flow',
      'transactions': 'Transactions',
      'no_transactions_found': 'No transactions found',
      'total_expenses': 'Total Expenses',
      'by_category': 'By Category',
      'uncategorized': 'Uncategorized',
      'percent_of_total': '{percent}% of total',
      'daily_breakdown': 'Daily Breakdown',
      'total_items': 'Total Items',
      'total_value': 'Total Value',
      'out_of_stock': 'Out of Stock',
      'low_stock_items_title': 'Low Stock Items',
      'all_items': 'All Items',
      'current_label': 'Current',
      'min_label': 'Min',
      'stock_label': 'Stock',
      'total_revenue': 'Total Revenue',
      'net_profit_loss': 'Net Profit / Loss',
      'profit_margin_label': 'Profit Margin: {percent}%',
      'revenue_breakdown': 'Revenue Breakdown',
      'expense_breakdown': 'Expense Breakdown',
      'average_order_value': 'Average Order Value',
      'period_breakdown': '{period} Breakdown',
      'cash_label': 'Cash',
      'credit_label': 'Credit',
      'invoice_count': '{count} invoice(s)',
      'daily': 'Daily',
      'weekly': 'Weekly',
      'monthly': 'Monthly',
      'week_of': 'Week of',
      'reminder_resolved': 'Reminder resolved',
      'failed_to_resolve_reminder': 'Failed to resolve reminder: {error}',
      'no_reminders': 'No Reminders',
      'all_reminders_resolved': 'All reminders are resolved',
      'unknown': 'Unknown',
      'customer_credit': 'Customer Credit',
      'supplier_payment': 'Supplier Payment',
      'customer_payment': 'Customer Payment',
      'salary': 'Salary',
      'due_date': 'Due Date',
      'summary': 'Summary',
      'stock_gone': 'Stock Gone',
      'stock_left': 'Stock Left',
      'sales': 'Sales',
      'gross_profit': 'Gross Profit',
      'sales_revenue': 'Sales Revenue',
      'cogs': 'COGS',
      'gross_margin_percent': 'Gross Margin %',
      'kpi': 'KPI',
      'value': 'Value',
      'metric': 'Metric',
      'invoice_wise_stock_gone': 'Invoice-wise Stock Gone',
      'customer_wise_breakdown': 'Customer-wise Breakdown',
      'profit_loss_summary': 'Profit/Loss Summary',
      'no_invoice_sales_in_range': 'No invoice sales in selected range',
      'no_customer_sales_in_range': 'No customer sales in selected range',
      'period_label': 'Period: {period} ({days} days)',
      'remaining_stock_snapshot': 'Remaining Stock Snapshot',
      'left_qty': 'Left Qty',
      'qty_label': 'Qty',
      'unknown_customer': 'Unknown Customer',
      'this_week': 'This week',
      'last_3_months': 'Last 3 months',
      'report_shared_successfully': 'Report shared successfully.',
      'report_ready_to_share': 'Report ready to share.',
      'unable_to_share_report': 'Unable to share report. Please try again.',
      'unable_to_generate_report_pdf':
          'Unable to generate report. Please try again.',
      'unable_to_load_pdf_friendly':
          'Unable to load PDF. Please try again later.',
      'page_x_of_y': 'Page {current} of {total}',
      'generated_by': 'Generated by',
      'failed_to_send_otp': 'Unable to send OTP. Please try again.',
      'failed_to_verify_otp':
          'Unable to verify OTP. Please check the code and try again.',
      'failed_to_refresh_token': 'Session expired. Please sign in again.',
      'failed_to_set_pin': 'Unable to set PIN. Please try again.',
      'failed_to_verify_pin': 'Unable to verify PIN. Please try again.',
      'failed_to_create_invoice': 'Unable to create invoice. Please try again.',
      'failed_to_load_invoices': 'Unable to load invoices. Please try again.',
      'failed_to_download_pdf': 'Unable to download PDF. Please try again.',
      'unexpected_error_occurred': 'Something went wrong. Please try again.',
      'invalid_phone_number': 'Please enter a valid phone number.',
      'invalid_otp_code':
          'Invalid or expired code. Please check and try again.',
      'no_internet_connection':
          'No internet connection. Please check and try again.',
      'team_and_roles': 'Team & Roles',
      'roles': 'Roles',
      'team': 'Team',
      'team_users': 'Team Users',
      'create_role': 'Create Role',
      'add_team_user': 'Add Team User',
      'change_role': 'Change Role',
      'role_name': 'Role Name',
      'role_name_hint': 'Salesman / Accountant / Storekeeper',
      'role_name_required': 'Role name is required',
      'name_phone_role_required': 'Name, phone and role are required',
      'name_email_role_required': 'Name, email and role are required',
      'select_role': 'Select a role',
      'no_roles_created_yet': 'No roles created yet',
      'no_team_users_yet': 'No team users yet',
      'create_at_least_one_role': 'Create at least one role first',
      'permissions_count': '{count} permissions',
      'role_with_value': 'Role: {role}',
      'role_created': 'Role created',
      'team_user_added': 'Team user added',
      'team_user_updated': 'Team user updated',
      'unable_to_create_role': 'Unable to create role. Please try again.',
      'unable_to_add_team_user': 'Unable to add team user. Please try again.',
      'unable_to_update_team_user':
          'Unable to update team user. Please try again.',
      'unable_to_load_team_access':
          'Unable to load team access. Please try again.',
      'update': 'Update',
      'status': 'Status',
      'previous_balance': 'Previous Balance',
      'new_balance': 'New Balance',
      'payment_history': 'Payment History',
      'receipt': 'Receipt',
      'amount_received': 'Amount Received',
      'received_now': 'Received Now',
      'payment_method': 'Method',
      'against_invoice': 'Against Invoice',
      'cash_payment': 'Cash',
      'bank_transfer': 'Bank Transfer',
      'cheque': 'Cheque',
      'statement': 'Statement',
      'this_quarter': 'This Quarter',
      'last_quarter': 'Last Quarter',
      'debit': 'Debit',
      'credit_column': 'Credit',
      'period_word': 'Period',
      'all_time': 'All Time',
      'partially_paid': 'Partially Paid',
      'amount_in_words': 'Amount in Words',
      'thank_you_for_business': 'Thank you for your business',
      'balance_due': 'Balance Due',
      'top_customers': 'Top Customers',
      'top_items': 'Top Items',
      'payment_mode_split': 'Payment Mode Split',
      'invoices_count': 'Invoices',
      'last_sale': 'Last Sale',
      'rupees_only_suffix': 'Only',
      'rate': 'Rate',
      'item_no': '#',
    },
    'ur': {
      'app_name': 'انشال کھاتا',
      'login': 'لاگ ان',
      'phone': 'فون',
      'enter_email_address': 'ای میل ایڈریس درج کریں',
      'send_otp': 'OTP بھیجیں',
      'verify_otp': 'OTP کی تصدیق کریں',
      'dashboard': 'ڈیش بورڈ',
      'cash_feature': 'نقد',
      'stock': 'اسٹاک',
      'invoices': 'انوائس',
      'customers': 'گاہک',
      'suppliers': 'سپلائرز',
      'expenses': 'اخراجات',
      'staff': 'عملہ',
      'banks': 'بینک',
      'reports': 'رپورٹس',
      'report': 'رپورٹ',
      'set_date': 'تاریخ مقرر کریں',
      'sms': 'ایس ایم ایس',
      'entries': 'اندراجات',
      'entry_detail': 'انٹری تفصیل',
      'running_balance': 'جاری بیلنس',
      'search': 'تلاش کریں',
      'filter_all': 'تمام',
      'filter_today': 'آج',
      'filter_this_month': 'اس مہینے',
      'filter_last_two_months': 'پچھلے 2 مہینے',
      'filter_this_year': 'اس سال',
      'filter_custom_range': 'اپنی مرضی کی مدت',
      'search_customers': 'گاہک تلاش کریں',
      'you_gave': 'آپ نے دیا',
      'you_got': 'آپ نے لیا',
      'you_will_get': 'آپ کو ملے گا',
      'you_will_give': 'آپ دیں گے',
      'settled_up': 'حساب برابر',
      'this_device': 'یہ ڈیوائس',
      'role_owner': 'مالک',
      'role_manager': 'مینیجر',
      'access_none': 'رسائی نہیں',
      'access_view': 'دیکھ سکتے ہیں',
      'access_edit': 'تبدیل کر سکتے ہیں',
      'access_manage': 'مکمل اختیار',
      'address_line_hint': 'پتہ درج کریں',
      'area_hint': 'علاقہ درج کریں',
      'business_address': 'کاروبار کا پتہ',
      'business_category_question': 'آپ کا کاروبار کس قسم میں آتا ہے؟',
      'business_label': 'کاروبار',
      'business_name_hint': 'کاروبار کا نام درج کریں',
      'business_type_question': 'یہ کس طرح کا کاروبار ہے؟',
      'city_hint': 'شہر درج کریں',
      'congratulations': 'مبارک ہو!',
      'enter_business_category': 'کاروبار کی قسم درج کریں',
      'enter_business_type': 'کاروبار کی نوعیت درج کریں',
      'enter_business_type_error': 'براہ کرم کاروبار کی نوعیت درج کریں',
      'enter_login_pin': 'لاگ اِن پن درج کریں',
      'enter_mobile_number': 'موبائل نمبر درج کریں',
      'finish': 'ختم کریں',
      'google_location': 'گوگل لوکیشن',
      'language_not_available': 'زبان دستیاب نہیں',
      'language_policy_notice': 'زبان کی پالیسی کا نوٹس',
      'location_not_available': 'لوکیشن دستیاب نہیں',
      'next': 'اگلا',
      'owner_name': 'مالک کا نام',
      'owner_name_hint': 'مالک کا نام درج کریں',
      'please_wait': 'براہ کرم انتظار کریں',
      'select_business_category': 'براہ کرم کاروبار کی قسم منتخب کریں',
      'select_your_language': 'اپنی زبان منتخب کریں',
      'start': 'شروع کریں',
      'use_biometric': 'بایومیٹرک استعمال کریں',
      'verifying': 'تصدیق ہو رہی ہے',
      'area': 'علاقہ',
      'city': 'شہر',
      'access_title': 'رسائی',
      'no_permission_section': 'آپ کو اس حصے تک رسائی کی اجازت نہیں ہے۔',
      'no_backups_found': 'کوئی مکمل بیک اپ نہیں ملا۔',
      'restore_backup': 'بیک اپ بحال کریں',
      'restore_backup_confirm': 'یہ اس ڈیوائس پر کاروبار کا ڈیٹا منتخب بیک اپ سے بدل دے گا۔ جاری رکھیں؟',
      'select_backup': 'بیک اپ منتخب کریں',
      'restore_backup_subtitle': 'محفوظ بیک اپ سے کاروبار کا ڈیٹا بحال کریں',
      'customer_access_restricted': 'آپ کے کردار میں گاہک شامل نہیں ہیں۔',
      'supplier_access_restricted': 'آپ کے کردار میں سپلائرز شامل نہیں ہیں۔',
      'bank_access_restricted': 'آپ کے کردار میں بینک شامل نہیں ہیں۔',
      'setting_pin': 'پن سیٹ ہو رہا ہے...',
      'no_modules_for_role': 'آپ کے کردار کے لیے کوئی ماڈیول دستیاب نہیں۔',
      'team_access': 'ٹیم رسائی',
      'no_active_stock_alerts': 'اسٹاک کا کوئی فعال الرٹ نہیں',
      'stock_alerts': 'اسٹاک الرٹس',
      'stock_alert_resolved': 'اسٹاک الرٹ حل ہو گیا',
      'alerts': 'الرٹس',
      'reminder_sms_sent': 'یاد دہانی کا SMS بھیج دیا گیا',
      'phone_number_missing': 'فون نمبر موجود نہیں',
      'unable_to_open_whatsapp': 'واٹس ایپ نہیں کھل سکا',
      'send_sms': 'SMS بھیجیں',
      'delete_item_title': '{item} حذف کریں؟',
      'category_grocery': 'کریانہ/گروسری',
      'category_textile': 'کپڑا/فیشن',
      'category_medical': 'میڈیکل',
      'category_electronics': 'الیکٹرانکس',
      'category_mobile': 'موبائل',
      'category_automobile': 'آٹو موبائل',
      'category_sports': 'کھیل',
      'category_kids': 'بچے/کھلونے',
      'category_hardware': 'ہارڈویئر/اوزار',
      'option_others': 'دیگر',
      'type_retail': 'ریٹیلر/دکان',
      'type_wholesale': 'ہول سیلر',
      'type_distributor': 'ڈسٹری بیوٹر',
      'type_manufacturer': 'مینوفیکچرر',
      'type_services': 'سروسز',
      'edit_payment': 'ادائیگی میں تبدیلی',
      'delete_customer': 'گاہک حذف کریں',
      'delete_customer_confirm':
          'کیا آپ واقعی {name} کو حذف کرنا چاہتے ہیں؟ یہ عمل واپس نہیں ہو سکتا۔',
      'deleting_customer': 'گاہک حذف کیا جا رہا ہے...',
      'customer_deleted_successfully': 'گاہک کامیابی سے حذف ہو گیا',
      'failed_to_delete_customer': 'گاہک کو حذف کرنے میں ناکامی',
      'customer_name_exists': 'اس نام کا گاہک پہلے سے موجود ہے',
      'feature_coming_soon': 'فیچر جلد آ رہا ہے',
      'add': 'شامل کریں',
      'create': 'بنائیں',
      'save': 'محفوظ کریں',
      'cancel': 'منسوخ',
      'delete': 'حذف کریں',
      'edit': 'ترمیم',
      'name': 'نام',
      'amount': 'رقم',
      'date': 'تاریخ',
      'description': 'تفصیل',
      'total': 'کل',
      'balance': 'بیلنس',
      'hide_balance': 'بیلنس چھپائیں',
      'show_balance': 'بیلنس دکھائیں',
      'no_data': 'کوئی ڈیٹا دستیاب نہیں',
      'loading': 'لوڈ ہو رہا ہے...',
      'error': 'خرابی',
      'request_timed_out':
          'درخواست کا وقت ختم ہو گیا۔ براہ کرم دوبارہ کوشش کریں۔',
      'something_went_wrong': 'کچھ غلط ہو گیا',
      'success': 'کامیابی',
      'invoice_created': 'انوائس بن گئی',
      'invoice_updated': 'انوائس اپ ڈیٹ ہو گئی',
      'invoice_deleted': 'انوائس حذف ہو گئی',
      'payment_updated': 'ادائیگی اپ ڈیٹ ہو گئی',
      'payment_deleted': 'ادائیگی حذف ہو گئی',
      'reminder_created': 'یاد دہانی محفوظ ہو گئی',
      'backup_share_subject': 'انشال کھاتہ بیک اپ',
      'share': 'شیئر کریں',
      'whatsapp': 'واٹس ایپ',
      'invoice': 'انوائس',
      'invoice_number': 'انوائس نمبر',
      'invoice_type': 'انوائس کی قسم',
      'cash': 'نقد',
      'credit': 'کریڈٹ',
      'paid': 'ادا شدہ',
      'due': 'واجب الادا',
      'reminders': 'یاد دہانیاں',
      'devices': 'آلات',
      'settings': 'ترتیبات',
      'logout': 'لاگ آؤٹ',
      'welcome_back': 'خوش آمدید!',
      'welcome_to_enshaal_khata': 'انشال کھاتا میں خوش آمدید',
      'manage_business': 'اپنے کاروباری اکاؤنٹس کو موثر طریقے سے منظم کریں',
      'manage_business_easily': 'اپنے کاروباری اکاؤنٹس کو آسانی سے منظم کریں',
      'get_started': 'شروع کریں',
      'otp_info': 'ہم آپ کے فون نمبر کی تصدیق کے لیے 6 ہندسوں کا OTP بھیجیں گے',
      'otp_sent_successfully': 'OTP کامیابی سے بھیج دیا گیا',
      'resend_otp': 'OTP دوبارہ بھیجیں',
      'resend_in': 'دوبارہ بھیجیں',
      'seconds': 'سیکنڈ',
      'enter_verification_code': 'تصدیقی کوڈ درج کریں',
      'we_sent_code_to': 'ہم نے 6 ہندسوں کا کوڈ بھیجا',
      'verification_code': 'تصدیقی کوڈ',
      'didnt_receive_code': 'کوڈ موصول نہیں ہوا؟',
      'todays_summary': 'آج کا خلاصہ',
      'cash_balance': 'نقد بیلنس',
      'todays_sales': 'آج کی فروخت',
      'quick_actions': 'فوری اعمال',
      'home': 'ہوم',
      'more': 'مزید',
      'sale': 'فروخت',
      'money': 'رقم',
      'bill': 'بل',
      'overview': 'جائزہ',
      'total_sales': 'کل فروخت',
      'cash_in': 'نقد آمد',
      'cash_out': 'نقد خرچ',
      'in_label': 'ان',
      'out_label': 'آؤٹ',
      'synced': 'ہم آہنگ',
      'pending': 'زیر التواء',
      'failed': 'ناکام',
      'sync_status': 'ہم آہنگی کی حالت',
      'sync_now': 'ابھی ہم آہنگ کریں',
      'retry_failed': 'ناکام دوبارہ آزمائیں',
      'offline': 'آف لائن',
      'online': 'آن لائن',
      'offline_data_may_be_incomplete': 'آف لائن ڈیٹا نامکمل ہو سکتا ہے۔',
      'online_required': 'انٹرنیٹ کنکشن درکار ہے۔',
      'management': 'انتظام',
      'item': 'آئٹم',
      'transaction': 'لین دین',
      'type': 'قسم',
      'optional': 'اختیاری',
      'source': 'ماخذ',
      'remarks': 'نوٹس',
      'failed_to_load_data': 'ڈیٹا لوڈ نہیں ہو سکا',
      'retry': 'دوبارہ کوشش',
      'todays_balance': 'آج کا بیلنس',
      'start_by_adding_cash_transaction': 'اپنا پہلا نقد لین دین شامل کریں',
      'transaction_type': 'لین دین کی قسم',
      'transaction_created_successfully': 'لین دین کامیابی سے بن گیا',
      'additional_notes': 'اضافی نوٹس',
      'example_sales_purchase': 'مثلاً، فروخت، خرید',
      'add_first_customer': 'اپنا پہلا گاہک شامل کریں',
      'switch_business': 'کاروبار تبدیل کریں',
      'create_new_business': 'نیا کاروبار بنائیں',
      'select_business': 'کاروبار منتخب کریں',
      'date_range': 'تاریخ کی حد',
      'sales_report': 'سیلز رپورٹ',
      'cash_flow_report': 'کیش فلو رپورٹ',
      'expense_report': 'اخراجات رپورٹ',
      'stock_report': 'اسٹاک رپورٹ',
      'profit_loss_report': 'نفع و نقصان رپورٹ',
      'refresh': 'تازہ کریں',
      'filter': 'فلٹر',
      'add_transaction': 'لین دین شامل کریں',
      'add_customer': 'گاہک شامل کریں',
      'add_customers': 'گاہک شامل کریں',
      'add_entries_maintain_khata': 'انٹریز شامل کریں، کھاتا برقرار رکھیں',
      'send_payment_reminders': 'ادائیگی کی یاد دہانیاں بھیجیں',
      'create_invoice': 'انوائس بنائیں',
      'no_invoices': 'کوئی انوائس نہیں',
      'no_customers': 'کوئی گاہک نہیں',
      'no_transactions': 'کوئی لین دین نہیں',
      'mark_resolved': 'حل شدہ نشان زد کریں',
      'resolved': 'حل شدہ',
      'overdue': 'زائد المیعاد',
      'khata': 'کھاتا',
      'business': 'کاروبار',
      'create_business': 'نیا کاروبار بنائیں',
      'language': 'زبان',
      'language_settings': 'زبان کی ترتیبات',
      'select_language': 'زبان منتخب کریں',
      'english': 'انگریزی',
      'urdu': 'اردو',
      'arabic': 'عربی',
      'business_name': 'کاروبار کا نام',
      'email_optional': 'ای میل (اختیاری)',
      'address_optional': 'پتہ (اختیاری)',
      'business_type': 'کاروبار کی قسم',
      'custom_business_type': 'مخصوص کاروبار کی قسم',
      'language_preference': 'زبان کی ترجیح',
      'max_devices': 'زیادہ سے زیادہ آلات',
      'creating': 'بنایا جا رہا ہے...',
      'please_enter_custom_business_type':
          'براہ کرم مخصوص کاروبار کی قسم درج کریں',
      'retail_shop': 'ریٹیل شاپ',
      'wholesale': 'ہول سیل',
      'services': 'خدمات',
      'manufacturing': 'مینوفیکچرنگ',
      'restaurant_food': 'ریسٹورانٹ/کھانا',
      'other': 'دیگر',
      'stock_management': 'اسٹاک مینجمنٹ',
      'add_stock_item': 'اسٹاک آئٹم شامل کریں',
      'stock_item_created_successfully': 'اسٹاک آئٹم کامیابی سے بن گیا',
      'edit_stock_item': 'آئٹم میں تبدیلی',
      'set_up_digi_khata': 'انشال کھاتا سیٹ اپ کریں',
      'business_ready': '{business} تیار ہے!',
      'profile_and_business': 'پروفائل اور کاروبار',
      'your_name': 'آپ کا نام',
      'name_saved': 'نام محفوظ ہو گیا',
      'not_set': 'درج نہیں',
      'business_details': 'کاروبار کی تفصیلات',
      'business_details_saved': 'کاروبار کی تفصیلات محفوظ ہو گئیں',
      'business_phone_fixed': 'کاروبار کا فون نمبر تبدیل نہیں کیا جا سکتا۔',
      'time_zone': 'ٹائم زون',
      'time_zone_help': 'رپورٹس میں کاروباری دن کب شروع اور ختم ہوتا ہے، یہ اسی سے طے ہوتا ہے۔',
      'stock_item_updated': 'آئٹم محفوظ ہو گیا',
      'stock_quantity_edit_hint': 'مقدار بدلنے کے لیے اسٹاک اِن یا اسٹاک آؤٹ استعمال کریں تاکہ تبدیلی ریکارڈ میں رہے۔',
      'item_name': 'آئٹم کا نام',
      'enter_item_name': 'آئٹم کا نام درج کریں',
      'sku_optional': 'SKU (اختیاری)',
      'sku_code': 'SKU کوڈ',
      'barcode_optional': 'بارکوڈ (اختیاری)',
      'barcode': 'بارکوڈ',
      'purchase_price': 'خریداری قیمت',
      'sale_price': 'فروخت قیمت',
      'unit': 'یونٹ',
      'pieces': 'عدد (pcs)',
      'kilogram': 'کلوگرام (kg)',
      'liter': 'لیٹر',
      'meter': 'میٹر',
      'box': 'باکس',
      'pack': 'پیک',
      'opening_stock': 'ابتدائی اسٹاک',
      'min_stock_threshold_optional': 'کم از کم اسٹاک حد (اختیاری)',
      'alert_when_stock_below': 'جب اسٹاک اس سے کم ہو تو الرٹ کریں',
      'description_optional': 'تفصیل (اختیاری)',
      'item_description': 'آئٹم کی تفصیل',
      'create_item': 'آئٹم بنائیں',
      'no_stock_items': 'کوئی اسٹاک آئٹم نہیں',
      'start_by_adding_stock_item': 'اپنا پہلا اسٹاک آئٹم شامل کریں',
      'low_stock': 'کم اسٹاک',
      'stock_value': 'اسٹاک ویلیو',
      'stock_in': 'اسٹاک اِن',
      'stock_out': 'اسٹاک آؤٹ',
      'stock_in_success': 'اسٹاک کامیابی سے شامل ہوا',
      'stock_out_success': 'اسٹاک کامیابی سے نکالا گیا',
      'confirm_stock_removal': 'اسٹاک نکالنے کی تصدیق',
      'remove': 'ہٹائیں',
      'remove_stock': 'اسٹاک ہٹائیں',
      'add_stock': 'اسٹاک شامل کریں',
      'unit_price': 'یونٹ قیمت',
      'purchase_price_per_unit': 'فی یونٹ خریداری قیمت',
      'sale_price_per_unit': 'فی یونٹ فروخت قیمت',
      'quantity': 'مقدار',
      'enter_quantity': 'مقدار درج کریں',
      'remarks_optional': 'نوٹس (اختیاری)',
      'required': 'ضروری ہے',
      'enter_amount': 'رقم درج کریں',
      'create_first_invoice': 'اپنا پہلا انوائس بنائیں',
      'share_invoice': 'انوائس شیئر کریں',
      'other_apps': 'دیگر ایپس',
      'total_amount': 'کل رقم',
      'filter_invoices': 'انوائس فلٹر کریں',
      'start_date': 'شروع کی تاریخ',
      'end_date': 'اختتام کی تاریخ',
      'select_date': 'تاریخ منتخب کریں',
      'all': 'سب',
      'apply': 'لاگو کریں',
      'error_sharing_invoice': 'انوائس شیئر کرنے میں خرابی',
      'whatsapp_opened_attach_pdf':
          'واٹس ایپ کھل گیا۔ براہ کرم پی ڈی ایف فائل دستی طور پر منسلک کریں۔',
      'customer': 'گاہک',
      'customer_name': 'گاہک کا نام',
      'customer_created_successfully': 'گاہک کامیابی سے بن گیا',
      'save_customer': 'گاہک محفوظ کریں',
      'customer_required': 'تمام انوائسز کے لیے گاہک ضروری ہے',
      'select_customer': 'گاہک منتخب کریں',
      'search_customer': 'گاہک تلاش کریں...',
      'no_customers_found': 'کوئی گاہک نہیں ملا',
      'no_results_found': 'کوئی نتیجہ نہیں ملا',
      'select_from_stock': 'اسٹاک سے منتخب کریں',
      'select_stock_item': 'اسٹاک آئٹم منتخب کریں',
      'no_stock_items_available':
          'کوئی اسٹاک آئٹم دستیاب نہیں۔ دستی طور پر آئٹم کی تفصیلات درج کریں۔',
      'or': 'یا',
      'price': 'قیمت',
      'supplier': 'سپلائر',
      'supplier_name': 'سپلائر کا نام',
      'add_supplier': 'سپلائر شامل کریں',
      'add_suppliers': 'سپلائر شامل کریں',
      'add_first_supplier': 'اپنا پہلا سپلائر شامل کریں',
      'supplier_created_successfully': 'سپلائر کامیابی سے بن گیا',
      'save_supplier': 'سپلائر محفوظ کریں',
      'no_suppliers': 'کوئی سپلائر نہیں',
      'tax_amount': 'ٹیکس رقم',
      'discount_amount': 'ڈسکاؤنٹ رقم',
      'manual_amount': 'دستی رقم',
      'manual_amount_required': 'براہ کرم دستی رقم درج کریں',
      'manual_mode_items_ignored':
          'دستی رقم موڈ میں شامل آئٹمز نظر انداز کیے جائیں گے۔',
      'items': 'آئٹمز',
      'add_item': 'آئٹم شامل کریں',
      'no_items_added': 'کوئی آئٹم شامل نہیں۔ "آئٹم شامل کریں" پر کلک کریں۔',
      'please_add_item': 'براہ کرم انوائس میں کم از کم ایک آئٹم شامل کریں',
      'please_fill_required_fields': 'براہ کرم تمام ضروری فیلڈز صحیح بھرें',
      'item_name_required': 'آئٹم کا نام ضروری ہے',
      'valid_quantity_required': 'درست مقدار ضروری ہے',
      'valid_price_required': 'درست قیمت ضروری ہے',
      'select_from_stock_optional': 'اسٹاک سے منتخب کریں (اختیاری)',
      'or_enter_manually_below': 'یا نیچے دستی طور پر درج کریں',
      'enter_manually': 'دستی طور پر درج کریں',
      'insufficient_stock': 'ناکافی اسٹاک۔ دستیاب',
      'cannot_add_item_insufficient_stock':
          'آئٹم شامل نہیں ہو سکتا: اسٹاک ناکافی ہے',
      'failed_to_add_item': 'آئٹم شامل نہیں ہو سکا',
      'remove_item_confirm': 'کیا آپ "{item}" کو اس انوائس سے ہٹانا چاہتے ہیں؟',
      'subtotal': 'جزوی مجموعہ',
      'error_loading_pdf': 'پی ڈی ایف لوڈ کرنے میں خرابی',
      'failed_to_load_transactions': 'لین دین لوڈ نہیں ہو سکا',
      'payment_recorded_successfully': 'ادائیگی کامیابی سے ریکارڈ ہو گئی',
      'failed_to_record_payment': 'ادائیگی ریکارڈ نہیں ہو سکی',
      'current_balance': 'موجودہ بیلنس',
      'outstanding_dues': 'بقایا جات',
      'no_transactions_yet': 'ابھی تک کوئی لین دین نہیں',
      'credit_invoice': 'کریڈٹ انوائس',
      'payment_received': 'ادائیگی موصول',
      'record_payment': 'ادائیگی ریکارڈ کریں',
      'link_to_invoice_optional': 'انوائس سے لنک کریں (اختیاری)',
      'select_invoice_or_general': 'انوائس منتخب کریں یا عمومی ادائیگی رکھیں',
      'select_invoice_helper':
          'اس ادائیگی کو انوائس سے لنک کریں یا خالی چھوڑ دیں',
      'general_payment': 'عمومی ادائیگی (انوائس سے لنک نہیں)',
      'unpaid': 'غیر ادا شدہ',
      'enter_payment_amount': 'ادائیگی کی رقم درج کریں',
      'please_enter_payment_amount': 'براہ کرم ادائیگی کی رقم درج کریں',
      'please_enter_valid_amount': 'براہ کرم 0 سے زیادہ درست رقم درج کریں',
      'record': 'ریکارڈ کریں',
      'no_route_for': 'کوئی روٹ نہیں: {route}',
      'phone_hint': '03XX XXXXXXX',
      'otp': 'OTP',
      'otp_hint': '123456',
      'bank_accounts': 'بینک اکاؤنٹس',
      'add_bank_account': 'بینک اکاؤنٹ شامل کریں',
      'total_bank_balance': 'کل بینک بیلنس',
      'transfer': 'ٹرانسفر',
      'cash_to_bank': 'کیش سے بینک',
      'bank_to_cash': 'بینک سے کیش',
      'select_bank_account': 'بینک اکاؤنٹ منتخب کریں',
      'transfer_completed': 'ٹرانسفر کامیابی سے مکمل ہوگیا',
      'add_bank': 'بینک شامل کریں',
      'add_banks': 'بینک شامل کریں',
      'manage_bank_balance': 'بینک بیلنس منظم کریں',
      'bank_account_created_successfully': 'بینک اکاؤنٹ کامیابی سے بن گیا',
      'bank_name': 'بینک کا نام',
      'bank_name_hint': 'ABC بینک',
      'account_number': 'اکاؤنٹ نمبر',
      'account_number_hint': '1234567890',
      'account_holder_name_optional': 'اکاؤنٹ ہولڈر کا نام (اختیاری)',
      'account_holder_name_hint': 'جان ڈو',
      'branch_optional': 'برانچ (اختیاری)',
      'branch_hint': 'مین برانچ',
      'ifsc_code_optional': 'IBAN (اختیاری)',
      'ifsc_code_hint': 'PK36SCBL0000001123456702',
      'account_type': 'اکاؤنٹ کی قسم',
      'savings': 'سیونگ',
      'current': 'کرنٹ',
      'opening_balance': 'ابتدائی بیلنس',
      'add_account': 'اکاؤنٹ شامل کریں',
      'revoke_device': 'ڈیوائس منسوخ کریں',
      'revoke_device_confirmation':
          'کیا آپ واقعی اس ڈیوائس کو منسوخ کرنا چاہتے ہیں؟ یہ اس کاروباری اکاؤنٹ تک رسائی نہیں رکھ سکے گی۔',
      'revoke': 'منسوخ کریں',
      'device_revoked_successfully': 'ڈیوائس کامیابی سے منسوخ ہو گئی',
      'failed_to_revoke_device': 'ڈیوائس منسوخ کرنے میں ناکامی: {error}',
      'paired_devices': 'منسلک ڈیوائسز',
      'add_expense': 'خرچ شامل کریں',
      'expense_created_successfully': 'خرچ کامیابی سے بن گیا',
      'create_category': 'کیٹیگری بنائیں',
      'expense_category': 'خرچ کی کیٹیگری',
      'payment_mode': 'ادائیگی کا طریقہ',
      'bank': 'بینک',
      'create_expense_category': 'خرچ کی کیٹیگری بنائیں',
      'category_name': 'کیٹیگری کا نام',
      'category_name_hint': 'مثلاً، آفس سپلائیز، سفر، یوٹیلیٹیز',
      'category_description_hint': 'اس کیٹیگری کی اضافی تفصیل',
      'category_created_successfully': 'کیٹیگری کامیابی سے بن گئی',
      'security': 'سیکیورٹی',
      'appearance': 'ظاہری شکل',
      'data_management': 'ڈیٹا مینجمنٹ',
      'about': 'متعلق',
      'legal': 'قانونی',
      'app_lock': 'ایپ لاک',
      'require_pin_to_unlock': 'ایپ کھولنے کے لیے PIN لازمی',
      'biometric_authentication': 'بایومیٹرک توثیق',
      'use_fingerprint_or_face_id': 'فنگر پرنٹ یا فیس آئی ڈی استعمال کریں',
      'theme': 'تھیم',
      'system': 'سسٹم',
      'light': 'لائٹ',
      'dark': 'ڈارک',
      'currency': 'کرنسی',
      'clear_cache': 'کیچ صاف کریں',
      'clear_cached_data_and_images': 'کیچ شدہ ڈیٹا اور تصاویر صاف کریں',
      'export_data': 'ڈیٹا ایکسپورٹ کریں',
      'export_business_data': 'اپنے کاروبار کا ڈیٹا ایکسپورٹ کریں',
      'app_version': 'ایپ ورژن',
      'privacy_policy': 'رازداری پالیسی',
      'terms_of_service': 'سروس کی شرائط',
      'logout_confirm_message': 'کیا آپ واقعی لاگ آؤٹ کرنا چاہتے ہیں؟',
      'app_lock_enabled': 'ایپ لاک فعال ہو گیا',
      'app_lock_disabled': 'ایپ لاک غیر فعال ہو گیا',
      'enter_pin_to_disable_app_lock': 'ایپ لاک بند کرنے کے لیے PIN درج کریں',
      'biometric_not_available': 'اس ڈیوائس پر بایومیٹرک دستیاب نہیں',
      'enable_biometric_authentication': 'بایومیٹرک توثیق فعال کریں',
      'set_pin': 'PIN سیٹ کریں',
      'enter_pin': '4 ہندسوں کا PIN درج کریں',
      'pin_hint': '0000',
      'confirm_pin': 'PIN کی تصدیق کریں',
      'pins_do_not_match': 'PIN آپس میں نہیں ملتے',
      'incorrect_pin': 'غلط PIN',
      'add_bank_account_to_pay_by_bank':
          'بینک سے ادائیگی کے لیے بینک اکاؤنٹ شامل کریں',
      'walk_in_customer': 'عام گاہک',
      'update_available_title': 'نیا ورژن دستیاب ہے',
      'update_available_body': 'ورژن {version} انسٹال کے لیے تیار ہے۔',
      'update_required_title': 'اپ ڈیٹ ضروری ہے',
      'update_required_body': 'یہ ورژن اب استعمال نہیں ہو سکتا۔ ایپ چلانے کے لیے ورژن {version} پر اپ ڈیٹ کریں۔',
      'update_later': 'بعد میں',
      'update_downloading': 'اپ ڈیٹ ڈاؤن لوڈ ہو رہی ہے… {percent}%',
      'update_failed': 'اپ ڈیٹ ڈاؤن لوڈ نہیں ہو سکی۔ انٹرنیٹ چیک کر کے دوبارہ کوشش کریں۔',
      'update_install_hint': 'اینڈرائیڈ تصدیق مانگے گا۔ پہلی بار Enshaal Khata سے انسٹال کی اجازت دیں۔',
      'web_update_title': 'نیا ورژن دستیاب ہے',
      'web_update_body': 'نیا ورژن استعمال کرنے کے لیے ری لوڈ کریں۔',
      'reload': 'ری لوڈ',
      'ios_install_title': 'اپنے آئی فون پر انسٹال کریں',
      'ios_install_body': 'سفاری میں Share دبائیں (نئے آئی فون پر ⋯ مینو کے اندر)، پھر Add to Home Screen منتخب کریں۔',
      'got_it': 'ٹھیک ہے',
      'customer_required_for_credit': 'ادھار فروخت کے لیے گاہک منتخب کریں',
      'pin_locked_wait':
          'بہت زیادہ غلط PIN۔ {seconds} سیکنڈ بعد دوبارہ کوشش کریں۔',
      'not_enough_cash': 'ہاتھ میں نقد رقم کافی نہیں',
      'cash_will_go_negative':
          'ہاتھ میں نقد {balance} ہے۔ {amount} نقد ادا کرنے کے بعد {after} رہ جائیں گے۔ پھر بھی درج کریں؟',
      'record_anyway': 'پھر بھی درج کریں',
      'net_sales': 'خالص فروخت',
      'edit_customer': 'گاہک میں ترمیم کریں',
      'edit_supplier': 'سپلائر میں ترمیم کریں',
      'delete_supplier': 'سپلائر حذف کریں',
      'delete_contact_confirm':
          '{name} کو حذف کریں؟ ان کی تاریخ محفوظ رہے گی اور آپ بعد میں انہیں بحال کر سکتے ہیں۔',
      'settle_balance_before_delete':
          'حذف کرنے سے پہلے {name} کے ساتھ حساب برابر کریں۔',
      'sync_before_edit':
          'یہ اندراج ابھی صرف اس فون پر محفوظ ہے۔ پہلے سنک کریں، پھر ترمیم کریں۔',
      'archived': 'حذف شدہ',
      'restore': 'بحال کریں',
      'show_deleted': 'حذف شدہ دکھائیں',
      'restored': 'بحال ہو گیا',
      'no_deleted_contacts': 'کوئی حذف شدہ رابطہ نہیں۔ جو رابطہ آپ حذف کریں گے وہ یہاں نظر آئے گا اور بحال کیا جا سکے گا۔',
      'syncing_before_sign_out':
          'آپ کی تبدیلیاں سرور پر محفوظ کی جا رہی ہیں...',
      'unsynced_changes_will_be_lost':
          'اس ڈیوائس کی {count} تبدیلیاں سرور تک نہیں پہنچیں۔ لاگ آؤٹ کرنے سے یہ مٹ جائیں گی۔',
      'sign_out_anyway': 'پھر بھی لاگ آؤٹ کریں',
      'stock_value_at_cost': 'لاگت پر اسٹاک کی مالیت',
      'at_sale_price': 'قیمتِ فروخت پر',
      'expected_margin': 'متوقع منافع',
      'staff_salaries': 'عملے کی تنخواہیں',
      'cash_sales': 'نقد فروخت',
      'credit_sales': 'ادھار فروخت',
      'discounts_given': 'دی گئی رعایت',
      'tax_collected_not_income': 'وصول شدہ ٹیکس (آمدنی نہیں)',
      'profit_needs_connection':
          'منافع کے لیے فروخت شدہ مال کی لاگت اور تنخواہیں درکار ہیں، جو آن لائن ہونے پر لوڈ ہوتی ہیں۔',
      'forgot_pin': 'PIN بھول گئے؟',
      'forgot_pin_message':
          'PIN دوبارہ سیٹ کرنے کے لیے لاگ آؤٹ کریں اور اپنی ای میل پر بھیجے گئے کوڈ سے دوبارہ لاگ ان کریں۔',
      'set': 'سیٹ کریں',
      'verify': 'تصدیق کریں',
      'language_updated': 'زبان اپ ڈیٹ ہو گئی',
      'theme_updated': 'تھیم اپ ڈیٹ ہو گئی',
      'currency_updated': 'کرنسی اپ ڈیٹ ہو گئی۔ ایپ لوگو تبدیلی ظاہر کرے گا۔',
      'clear_cache_message':
          'یہ تمام کیچ شدہ ڈیٹا صاف کر دے گا۔ آپ کو دوبارہ سنک کرنا ہوگا۔ جاری رکھیں؟',
      'cache_cleared_successfully': 'کیچ کامیابی سے صاف ہو گیا',
      'data_export_coming_soon': 'ڈیٹا ایکسپورٹ فیچر جلد آ رہا ہے',
      'clear': 'صاف کریں',
      'add_staff': 'عملہ شامل کریں',
      'staff_member_created_successfully': 'عملہ رکن کامیابی سے بن گیا',
      'role': 'عہدہ',
      'record_salary': 'تنخواہ درج کریں',
      'salary_recorded_successfully': 'تنخواہ کامیابی سے درج ہوگئی',
      'select_staff': 'عملہ منتخب کریں',
      'purchase_recorded_successfully': 'خریداری کامیابی سے ریکارڈ ہو گئی',
      'record_purchase': 'خریداری ریکارڈ کریں',
      'record_purchase_for': 'خریداری ریکارڈ کریں - {supplier}',
      'purchase_amount': 'خریداری کی رقم',
      'manage_purchases': 'خریداریاں منظم کریں',
      'resolve_sync_conflicts': 'سنک تنازعات حل کریں',
      'all_conflicts_resolved_successfully':
          'تمام تنازعات کامیابی سے حل ہو گئے',
      'this_field': 'یہ فیلڈ',
      'field_is_required': '{field} درکار ہے',
      'invalid_phone_number_format': 'فون نمبر کا فارمیٹ غلط ہے',
      'phone_digits_only': 'فون نمبر میں صرف ہندسے ہوں',
      'otp_required': 'OTP درکار ہے',
      'otp_must_be_6_digits': 'OTP 6 ہندسوں کا ہونا چاہیے',
      'otp_digits_only': 'OTP میں صرف ہندسے ہوں',
      'pin_required': 'PIN درکار ہے',
      'pin_must_be_4_digits': 'PIN 4 ہندسوں کا ہونا چاہیے',
      'pin_digits_only': 'PIN میں صرف ہندسے ہوں',
      'email_required': 'ای میل درکار ہے',
      'invalid_email_address': 'درست ای میل ایڈریس درج کریں',
      'amount_required': 'رقم درکار ہے',
      'invalid_amount': 'درست رقم درج کریں',
      'amount_must_be_greater_than_zero': 'رقم 0 سے زیادہ ہونی چاہیے',
      'quantity_required': 'مقدار درکار ہے',
      'invalid_quantity': 'درست مقدار درج کریں',
      'quantity_must_be_greater_than_zero': 'مقدار 0 سے زیادہ ہونی چاہیے',
      'field_must_be_at_least': '{field} کم از کم {min} حروف پر مشتمل ہو',
      'field_must_be_at_most': '{field} زیادہ سے زیادہ {max} حروف پر مشتمل ہو',
      'field_cannot_be_negative': '{field} منفی نہیں ہو سکتا',
      'no_bank_accounts': 'کوئی بینک اکاؤنٹ نہیں',
      'add_first_bank_account': 'اپنا پہلا بینک اکاؤنٹ شامل کریں',
      'no_devices': 'کوئی ڈیوائس نہیں',
      'unknown_device': 'نامعلوم ڈیوائس',
      'sign_in_to_add_device':
          'کسی اور فون پر اپنی ای میل سے سائن ان کریں، وہ یہاں شامل ہو جائے گا۔',
      'active': 'فعال',
      'inactive': 'غیر فعال',
      'last_sync': 'آخری سنک',
      'no_categories_available': 'کوئی کیٹیگری دستیاب نہیں۔',
      'no_expenses': 'کوئی اخراجات نہیں',
      'start_tracking_expenses': 'اپنے کاروباری اخراجات کو ٹریک کرنا شروع کریں',
      'expense': 'خرچ',
      'items_optional': 'آئٹمز (اختیاری)',
      'no_items_added_for_purchase':
          'کوئی آئٹم شامل نہیں۔ آپ آئٹمز شامل کر سکتے ہیں یا صرف کل رقم درج کریں۔',
      'failed_to_record_purchase': 'خریداری ریکارڈ کرنے میں ناکامی',
      'current_stock': 'موجودہ اسٹاک',
      'from': 'سے',
      'purchase': 'خریداری',
      'payment_made': 'ادائیگی کی گئی',
      'no_staff_members': 'کوئی عملہ نہیں',
      'add_first_staff_member': 'اپنا پہلا عملہ رکن شامل کریں',
      'staff_name': 'عملہ کا نام',
      'name_hint': 'پورا نام',
      'role_optional': 'عہدہ (اختیاری)',
      'role_hint': 'منیجر، سیلز پرسن وغیرہ',
      'phone_optional': 'فون (اختیاری)',
      'email': 'ای میل',
      'email_hint': 'ای میل ایڈریس',
      'address_hint': 'گلی، علاقہ، شہر',
      'supplier_name_hint': 'سپلائر کا نام',
      'customer_name_hint': 'گاہک کا نام',
      'sync_conflicts_detected': 'سنک تنازعات کی نشاندہی',
      'sync_conflicts_description':
          'سرور پر ان آئٹمز کے نئے ورژن ہیں۔ ہر تنازع کے لیے کون سا ورژن رکھنا ہے منتخب کریں۔',
      'no_conflicts_to_resolve': 'حل کرنے کے لیے کوئی تنازع نہیں',
      'resolve_all_conflicts': 'تمام تنازعات حل کریں',
      'failed_to_resolve_conflicts': 'تنازعات حل کرنے میں ناکامی: {error}',
      'id_label': 'آئی ڈی: {id}',
      'server_version': 'سرور ورژن',
      'your_version': 'آپ کا ورژن',
      'updated': 'اپ ڈیٹ',
      'closing_balance': 'اختتامی بیلنس',
      'total_inflow': 'کل آمد',
      'total_outflow': 'کل اخراج',
      'net_cash_flow': 'خالص کیش فلو',
      'transactions': 'لین دین',
      'no_transactions_found': 'کوئی لین دین نہیں ملا',
      'total_expenses': 'کل اخراجات',
      'by_category': 'قسم کے لحاظ سے',
      'uncategorized': 'بغیر قسم',
      'percent_of_total': 'کل کا {percent}%',
      'daily_breakdown': 'روزانہ تفصیل',
      'total_items': 'کل آئٹمز',
      'total_value': 'کل قدر',
      'out_of_stock': 'اسٹاک ختم',
      'low_stock_items_title': 'کم اسٹاک آئٹمز',
      'all_items': 'تمام آئٹمز',
      'current_label': 'موجودہ',
      'min_label': 'کم از کم',
      'stock_label': 'اسٹاک',
      'total_revenue': 'کل آمدنی',
      'net_profit_loss': 'خالص نفع / نقصان',
      'profit_margin_label': 'نفع کا مارجن: {percent}%',
      'revenue_breakdown': 'آمدنی کی تفصیل',
      'expense_breakdown': 'اخراجات کی تفصیل',
      'average_order_value': 'اوسط آرڈر ویلیو',
      'period_breakdown': '{period} تفصیل',
      'cash_label': 'نقد',
      'credit_label': 'ادھار',
      'invoice_count': '{count} انوائس',
      'daily': 'روزانہ',
      'weekly': 'ہفتہ وار',
      'monthly': 'ماہانہ',
      'week_of': 'ہفتہ از',
      'reminder_resolved': 'یاددہانی حل ہو گئی',
      'failed_to_resolve_reminder': 'یاددہانی حل کرنے میں ناکامی: {error}',
      'no_reminders': 'کوئی یاددہانی نہیں',
      'all_reminders_resolved': 'تمام یاددہانیاں حل ہو چکی ہیں',
      'unknown': 'نامعلوم',
      'customer_credit': 'گاہک کریڈٹ',
      'supplier_payment': 'سپلائر ادائیگی',
      'customer_payment': 'کسٹمر ادائیگی',
      'salary': 'تنخواہ',
      'due_date': 'آخری تاریخ',
      'summary': 'خلاصہ',
      'stock_gone': 'فروخت شدہ اسٹاک',
      'stock_left': 'باقی اسٹاک',
      'sales': 'فروخت',
      'gross_profit': 'مجموعی منافع',
      'sales_revenue': 'فروخت کی آمدنی',
      'cogs': 'لاگتِ فروخت',
      'gross_margin_percent': 'مجموعی مارجن %',
      'kpi': 'اشاریہ',
      'value': 'قدر',
      'metric': 'پیمانہ',
      'invoice_wise_stock_gone': 'انوائس کے لحاظ سے فروخت',
      'customer_wise_breakdown': 'گاہک کے لحاظ سے تفصیل',
      'profit_loss_summary': 'منافع/نقصان کا خلاصہ',
      'no_invoice_sales_in_range': 'منتخب مدت میں کوئی انوائس فروخت نہیں',
      'no_customer_sales_in_range': 'منتخب مدت میں کوئی گاہک فروخت نہیں',
      'period_label': 'مدت: {period} ({days} دن)',
      'remaining_stock_snapshot': 'باقی اسٹاک کا جائزہ',
      'left_qty': 'باقی مقدار',
      'qty_label': 'مقدار',
      'unknown_customer': 'نامعلوم گاہک',
      'this_week': 'اس ہفتے',
      'last_3_months': 'پچھلے 3 مہینے',
      'report_shared_successfully': 'رپورٹ کامیابی سے شیئر ہو گئی۔',
      'report_ready_to_share': 'رپورٹ شیئر کرنے کے لیے تیار ہے۔',
      'unable_to_share_report':
          'رپورٹ شیئر نہیں ہو سکی۔ براہ کرم دوبارہ کوشش کریں۔',
      'unable_to_generate_report_pdf':
          'رپورٹ تیار نہیں ہو سکی۔ براہ کرم دوبارہ کوشش کریں۔',
      'unable_to_load_pdf_friendly':
          'پی ڈی ایف لوڈ نہیں ہو سکی۔ بعد میں کوشش کریں۔',
      'page_x_of_y': 'صفحہ {current} از {total}',
      'generated_by': 'تیار کردہ',
      'failed_to_send_otp': 'OTP بھیجا نہیں جا سکا۔ براہ کرم دوبارہ کوشش کریں۔',
      'failed_to_verify_otp':
          'OTP کی تصدیق نہیں ہو سکی۔ براہ کرم کوڈ چیک کریں۔',
      'failed_to_refresh_token':
          'سیشن ختم ہو گیا۔ براہ کرم دوبارہ سائن ان کریں۔',
      'failed_to_set_pin': 'PIN سیٹ نہیں ہو سکا۔ براہ کرم دوبارہ کوشش کریں۔',
      'failed_to_verify_pin':
          'PIN کی تصدیق نہیں ہو سکی۔ براہ کرم دوبارہ کوشش کریں۔',
      'failed_to_create_invoice':
          'انوائس نہیں بن سکی۔ براہ کرم دوبارہ کوشش کریں۔',
      'failed_to_load_invoices':
          'انوائسز لوڈ نہیں ہو سکیں۔ براہ کرم دوبارہ کوشش کریں۔',
      'failed_to_download_pdf':
          'پی ڈی ایف ڈاؤن لوڈ نہیں ہو سکی۔ براہ کرم دوبارہ کوشش کریں۔',
      'unexpected_error_occurred': 'کچھ غلط ہو گیا۔ براہ کرم دوبارہ کوشش کریں۔',
      'invalid_phone_number': 'براہ کرم درست فون نمبر درج کریں۔',
      'invalid_otp_code':
          'کوڈ غلط یا میعاد ختم ہو چکی ہے۔ براہ کرم دوبارہ کوشش کریں۔',
      'no_internet_connection':
          'انٹرنیٹ کنکشن نہیں ہے۔ براہ کرم چیک کر کے دوبارہ کوشش کریں۔',
      'team_and_roles': 'ٹیم اور کردار',
      'roles': 'کردار',
      'team': 'ٹیم',
      'team_users': 'ٹیم صارفین',
      'create_role': 'کردار بنائیں',
      'add_team_user': 'ٹیم صارف شامل کریں',
      'change_role': 'کردار تبدیل کریں',
      'role_name': 'کردار کا نام',
      'role_name_hint': 'سیلزمین / اکاؤنٹنٹ / اسٹور کیپر',
      'role_name_required': 'کردار کا نام درکار ہے',
      'name_phone_role_required': 'نام، فون اور کردار درکار ہیں',
      'name_email_role_required': 'نام، ای میل اور کردار درکار ہیں',
      'select_role': 'کردار منتخب کریں',
      'no_roles_created_yet': 'ابھی کوئی کردار نہیں بنایا گیا',
      'no_team_users_yet': 'ابھی کوئی ٹیم صارف نہیں',
      'create_at_least_one_role': 'پہلے کم از کم ایک کردار بنائیں',
      'permissions_count': '{count} اجازتیں',
      'role_with_value': 'کردار: {role}',
      'role_created': 'کردار بن گیا',
      'team_user_added': 'ٹیم صارف شامل ہو گیا',
      'team_user_updated': 'ٹیم صارف اپ ڈیٹ ہو گیا',
      'unable_to_create_role': 'کردار نہیں بن سکا۔ براہ کرم دوبارہ کوشش کریں۔',
      'unable_to_add_team_user':
          'ٹیم صارف شامل نہیں ہو سکا۔ براہ کرم دوبارہ کوشش کریں۔',
      'unable_to_update_team_user':
          'ٹیم صارف اپ ڈیٹ نہیں ہو سکا۔ براہ کرم دوبارہ کوشش کریں۔',
      'unable_to_load_team_access':
          'ٹیم رسائی لوڈ نہیں ہو سکی۔ براہ کرم دوبارہ کوشش کریں۔',
      'update': 'اپ ڈیٹ',
      'status': 'اسٹیٹس',
      'previous_balance': 'پچھلا بیلنس',
      'new_balance': 'نیا بیلنس',
      'payment_history': 'ادائیگی کی تاریخ',
      'receipt': 'رسید',
      'amount_received': 'وصول شدہ رقم',
      'received_now': 'ابھی وصول ہوا',
      'payment_method': 'طریقہ',
      'against_invoice': 'انوائس کے مقابلے میں',
      'cash_payment': 'نقد',
      'bank_transfer': 'بینک ٹرانسفر',
      'cheque': 'چیک',
      'statement': 'اسٹیٹمنٹ',
      'this_quarter': 'یہ سہ ماہی',
      'last_quarter': 'پچھلی سہ ماہی',
      'debit': 'ڈیبٹ',
      'credit_column': 'کریڈٹ',
      'period_word': 'مدت',
      'all_time': 'تمام وقت',
      'partially_paid': 'جزوی ادائیگی',
      'amount_in_words': 'رقم لفظوں میں',
      'thank_you_for_business': 'آپ کے کاروبار کا شکریہ',
      'balance_due': 'بقایا رقم',
      'top_customers': 'سرفہرست گاہک',
      'top_items': 'سرفہرست اشیاء',
      'payment_mode_split': 'ادائیگی کے طریقے کی تقسیم',
      'invoices_count': 'انوائسز',
      'last_sale': 'آخری فروخت',
      'rupees_only_suffix': 'صرف',
      'rate': 'ریٹ',
      'item_no': '#',
    },
    'ar': {
      'app_name': 'إنشال خاطة',
      'login': 'تسجيل الدخول',
      'phone': 'رقم الهاتف',
      'enter_mobile_number': 'أدخل رقم الهاتف المحمول',
      'enter_email_address': 'أدخل عنوان البريد الإلكتروني',
      'please_wait': 'يرجى الانتظار',
      'language_not_available': 'اللغة غير متاحة',
      'select_your_language': 'اختر لغتك',
      'language_policy_notice': 'إشعار سياسة اللغة',
      'verifying': 'جارٍ التحقق',
      'enter_login_pin': 'أدخل رمز PIN لتسجيل الدخول',
      'forgot_pin': 'نسيت رمز PIN؟',
      'forgot_pin_message':
          'لإعادة تعيين رمز PIN، سجّل الخروج ثم سجّل الدخول مجددًا بالرمز المرسل إلى بريدك الإلكتروني.',
      'use_biometric': 'استخدم القياسات الحيوية',
      'send_otp': 'إرسال رمز التحقق',
      'verify_otp': 'تأكيد رمز التحقق',
      'dashboard': 'لوحة التحكم',
      'cash_feature': 'نقدي',
      'stock': 'المخزون',
      'invoices': 'الفواتير',
      'customers': 'العملاء',
      'suppliers': 'الموردون',
      'expenses': 'المصروفات',
      'staff': 'الموظفون',
      'banks': 'البنوك',
      'reports': 'التقارير',
      'report': 'تقرير',
      'set_date': 'تحديد التاريخ',
      'sms': 'رسالة نصية',
      'entries': 'الإدخالات',
      'entry_detail': 'تفاصيل الإدخال',
      'running_balance': 'الرصيد الجاري',
      'search': 'بحث',
      'filter_all': 'الكل',
      'filter_today': 'اليوم',
      'filter_this_month': 'هذا الشهر',
      'filter_last_two_months': 'آخر شهرين',
      'filter_this_year': 'هذا العام',
      'filter_custom_range': 'نطاق مخصص',
      'search_customers': 'البحث عن العملاء',
      'you_gave': 'أنت أعطيت',
      'you_got': 'أنت استلمت',
      'you_will_get': 'سوف تستلم',
      'you_will_give': 'سوف تعطي',
      'settled_up': 'لا يوجد رصيد مستحق',
      'this_device': 'هذا الجهاز',
      'role_owner': 'المالك',
      'role_manager': 'مدير',
      'access_none': 'بلا وصول',
      'access_view': 'عرض',
      'access_edit': 'تعديل',
      'access_manage': 'إدارة',
      'address_line_hint': 'أدخل العنوان',
      'area_hint': 'أدخل المنطقة',
      'business_address': 'عنوان النشاط التجاري',
      'business_category_question': 'ما فئة نشاطك التجاري؟',
      'business_label': 'النشاط التجاري',
      'business_name_hint': 'أدخل اسم النشاط التجاري',
      'business_type_question': 'ما نوع هذا النشاط التجاري؟',
      'city_hint': 'أدخل المدينة',
      'congratulations': 'تهانينا!',
      'enter_business_category': 'أدخل فئة النشاط التجاري',
      'enter_business_type': 'أدخل نوع النشاط التجاري',
      'enter_business_type_error': 'يرجى إدخال نوع النشاط التجاري',
      'finish': 'إنهاء',
      'google_location': 'موقع Google',
      'location_not_available': 'الموقع غير متاح',
      'next': 'التالي',
      'owner_name': 'اسم المالك',
      'owner_name_hint': 'أدخل اسم المالك',
      'select_business_category': 'يرجى اختيار فئة النشاط التجاري',
      'start': 'ابدأ',
      'area': 'المنطقة',
      'city': 'المدينة',
      'access_title': 'الوصول',
      'no_permission_section': 'ليس لديك إذن لفتح هذا القسم.',
      'no_backups_found': 'لم يتم العثور على نسخ احتياطية مكتملة.',
      'restore_backup': 'استعادة نسخة احتياطية',
      'restore_backup_confirm': 'سيستبدل هذا بيانات النشاط التجاري على هذا الجهاز بالنسخة الاحتياطية المحددة. هل تريد المتابعة؟',
      'select_backup': 'اختر نسخة احتياطية',
      'restore_backup_subtitle': 'استعادة بيانات النشاط التجاري من نسخة احتياطية محفوظة',
      'customer_access_restricted': 'دورك لا يشمل العملاء.',
      'supplier_access_restricted': 'دورك لا يشمل الموردين.',
      'bank_access_restricted': 'دورك لا يشمل البنوك.',
      'setting_pin': 'جارٍ تعيين رمز PIN...',
      'no_modules_for_role': 'لا توجد وحدات متاحة لدورك.',
      'team_access': 'وصول الفريق',
      'no_active_stock_alerts': 'لا توجد تنبيهات مخزون نشطة',
      'stock_alerts': 'تنبيهات المخزون',
      'stock_alert_resolved': 'تم حل تنبيه المخزون',
      'alerts': 'التنبيهات',
      'reminder_sms_sent': 'تم إرسال رسالة التذكير',
      'phone_number_missing': 'رقم الهاتف غير موجود',
      'unable_to_open_whatsapp': 'تعذر فتح واتساب',
      'send_sms': 'إرسال رسالة',
      'delete_item_title': 'حذف {item}؟',
      'category_grocery': 'بقالة',
      'category_textile': 'منسوجات/أزياء',
      'category_medical': 'طبي',
      'category_electronics': 'إلكترونيات',
      'category_mobile': 'هواتف محمولة',
      'category_automobile': 'سيارات',
      'category_sports': 'رياضة',
      'category_kids': 'أطفال/ألعاب',
      'category_hardware': 'عدد وأدوات',
      'option_others': 'أخرى',
      'type_retail': 'تاجر تجزئة/متجر',
      'type_wholesale': 'تاجر جملة',
      'type_distributor': 'موزع',
      'type_manufacturer': 'مصنّع',
      'type_services': 'خدمات',
      'edit_payment': 'تعديل الدفعة',
      'delete_customer': 'حذف العميل',
      'delete_customer_confirm':
          'هل أنت متأكد أنك تريد حذف {name}؟ لا يمكن التراجع عن هذا الإجراء.',
      'deleting_customer': 'جارٍ حذف العميل...',
      'customer_deleted_successfully': 'تم حذف العميل بنجاح',
      'failed_to_delete_customer': 'فشل حذف العميل',
      'customer_name_exists': 'اسم العميل موجود بالفعل',
      'feature_coming_soon': 'الميزة قريباً',
      'add': 'إضافة',
      'create': 'إنشاء',
      'save': 'حفظ',
      'cancel': 'إلغاء',
      'delete': 'حذف',
      'edit': 'تعديل',
      'name': 'الاسم',
      'amount': 'المبلغ',
      'date': 'التاريخ',
      'description': 'الوصف',
      'total': 'الإجمالي',
      'balance': 'الرصيد',
      'hide_balance': 'إخفاء الرصيد',
      'show_balance': 'إظهار الرصيد',
      'no_data': 'لا توجد بيانات',
      'loading': 'جاري التحميل...',
      'error': 'خطأ',
      'request_timed_out': 'انتهت مهلة الطلب. يرجى المحاولة مرة أخرى.',
      'something_went_wrong': 'حدث خطأ ما',
      'success': 'نجاح',
      'invoice_created': 'تم إنشاء الفاتورة',
      'invoice_updated': 'تم تحديث الفاتورة',
      'invoice_deleted': 'تم حذف الفاتورة',
      'payment_updated': 'تم تحديث الدفعة',
      'payment_deleted': 'تم حذف الدفعة',
      'reminder_created': 'تم حفظ التذكير',
      'backup_share_subject': 'نسخة احتياطية من إنشال كهاتا',
      'share': 'مشاركة',
      'whatsapp': 'واتساب',
      'invoice': 'فاتورة',
      'invoice_number': 'رقم الفاتورة',
      'invoice_type': 'نوع الفاتورة',
      'cash': 'نقدي',
      'credit': 'آجل',
      'paid': 'مدفوع',
      'due': 'مستحق',
      'reminders': 'التذكيرات',
      'devices': 'الأجهزة',
      'settings': 'الإعدادات',
      'logout': 'تسجيل الخروج',
      'welcome_back': 'مرحباً بعودتك!',
      'welcome_to_enshaal_khata': 'مرحباً بك في إنشال خاطة',
      'manage_business': 'إدارة حسابات عملك بسهولة',
      'manage_business_easily': 'إدارة حسابات عملك بسهولة',
      'get_started': 'ابدأ',
      'otp_info': 'سنرسل لك رمز التحقق المكون من 6 أرقام للتحقق من رقم هاتفك',
      'otp_sent_successfully': 'تم إرسال رمز التحقق بنجاح',
      'resend_otp': 'إعادة إرسال رمز التحقق',
      'resend_in': 'إعادة الإرسال خلال',
      'seconds': 'ثواني',
      'enter_verification_code': 'أدخل رمز التحقق',
      'we_sent_code_to': 'أرسلنا رمزاً مكوناً من 6 أرقام إلى',
      'verification_code': 'رمز التحقق',
      'didnt_receive_code': 'لم تستلم الرمز؟',
      'todays_summary': 'ملخص اليوم',
      'cash_balance': 'رصيد النقدية',
      'todays_sales': 'مبيعات اليوم',
      'quick_actions': 'إجراءات سريعة',
      'home': 'الرئيسية',
      'more': 'المزيد',
      'sale': 'البيع',
      'money': 'المال',
      'bill': 'فاتورة',
      'overview': 'نظرة عامة',
      'total_sales': 'إجمالي المبيعات',
      'cash_in': 'نقد داخل',
      'cash_out': 'نقد خارج',
      'in_label': 'داخل',
      'out_label': 'خارج',
      'synced': 'تمت المزامنة',
      'pending': 'معلّق',
      'failed': 'فشل',
      'sync_status': 'حالة المزامنة',
      'sync_now': 'زامن الآن',
      'retry_failed': 'إعادة محاولة الفاشلة',
      'offline': 'غير متصل',
      'online': 'متصل',
      'offline_data_may_be_incomplete':
          'قد تكون البيانات دون اتصال غير مكتملة.',
      'online_required': 'يلزم الاتصال بالإنترنت.',
      'management': 'إدارة',
      'item': 'عنصر',
      'transaction': 'معاملة',
      'type': 'نوع',
      'optional': 'اختياري',
      'source': 'المصدر',
      'remarks': 'ملاحظات',
      'failed_to_load_data': 'فشل تحميل البيانات',
      'retry': 'إعادة المحاولة',
      'todays_balance': 'رصيد اليوم',
      'start_by_adding_cash_transaction': 'ابدأ بإضافة أول معاملة نقدية',
      'transaction_type': 'نوع المعاملة',
      'transaction_created_successfully': 'تم إنشاء المعاملة بنجاح',
      'additional_notes': 'ملاحظات إضافية',
      'example_sales_purchase': 'مثال: المبيعات، الشراء',
      'add_first_customer': 'أضف أول عميل للبدء',
      'switch_business': 'تبديل النشاط',
      'create_new_business': 'إنشاء نشاط جديد',
      'select_business': 'اختر النشاط',
      'date_range': 'نطاق التاريخ',
      'sales_report': 'تقرير المبيعات',
      'cash_flow_report': 'تقرير التدفق النقدي',
      'expense_report': 'تقرير المصروفات',
      'stock_report': 'تقرير المخزون',
      'profit_loss_report': 'تقرير الربح والخسارة',
      'refresh': 'تحديث',
      'filter': 'تصفية',
      'add_transaction': 'إضافة معاملة',
      'add_customer': 'إضافة عميل',
      'add_customers': 'إضافة عملاء',
      'add_entries_maintain_khata': 'إضافة إدخالات، الحفاظ على الخاتا',
      'send_payment_reminders': 'إرسال تذكيرات الدفع',
      'create_invoice': 'إنشاء فاتورة',
      'no_invoices': 'لا توجد فواتير',
      'no_customers': 'لا يوجد عملاء',
      'no_transactions': 'لا توجد معاملات',
      'mark_resolved': 'وضع علامة تم الحل',
      'resolved': 'تم الحل',
      'overdue': 'متأخر',
      'khata': 'خاطة',
      'business': 'عمل',
      'create_business': 'إنشاء عمل جديد',
      'language': 'اللغة',
      'language_settings': 'إعدادات اللغة',
      'select_language': 'اختر اللغة',
      'english': 'الإنجليزية',
      'urdu': 'الأردية',
      'arabic': 'العربية',
      'business_name': 'اسم العمل',
      'email_optional': 'البريد الإلكتروني (اختياري)',
      'address_optional': 'العنوان (اختياري)',
      'business_type': 'نوع العمل',
      'custom_business_type': 'نوع عمل مخصص',
      'language_preference': 'تفضيل اللغة',
      'max_devices': 'الحد الأقصى للأجهزة',
      'creating': 'جاري الإنشاء...',
      'please_enter_custom_business_type': 'الرجاء إدخال نوع العمل المخصص',
      'retail_shop': 'متجر تجزئة',
      'wholesale': 'بيع بالجملة',
      'services': 'خدمات',
      'manufacturing': 'تصنيع',
      'restaurant_food': 'مطعم/طعام',
      'other': 'أخرى',
      'stock_management': 'إدارة المخزون',
      'add_stock_item': 'إضافة عنصر مخزون',
      'stock_item_created_successfully': 'تم إنشاء عنصر المخزون بنجاح',
      'edit_stock_item': 'تعديل العنصر',
      'set_up_digi_khata': 'إعداد إنشال خاطة',
      'business_ready': '{business} جاهز!',
      'profile_and_business': 'الملف الشخصي والنشاط التجاري',
      'your_name': 'اسمك',
      'name_saved': 'تم حفظ الاسم',
      'not_set': 'غير محدد',
      'business_details': 'تفاصيل النشاط التجاري',
      'business_details_saved': 'تم حفظ تفاصيل النشاط التجاري',
      'business_phone_fixed': 'لا يمكن تغيير رقم هاتف النشاط التجاري.',
      'time_zone': 'المنطقة الزمنية',
      'time_zone_help': 'تحدد بداية يوم العمل ونهايته في التقارير.',
      'stock_item_updated': 'تم حفظ العنصر',
      'stock_quantity_edit_hint': 'لتغيير الكمية استخدم إدخال مخزون أو إخراج مخزون حتى يبقى التغيير في السجل.',
      'item_name': 'اسم العنصر',
      'enter_item_name': 'أدخل اسم العنصر',
      'sku_optional': 'SKU (اختياري)',
      'sku_code': 'رمز SKU',
      'barcode_optional': 'باركود (اختياري)',
      'barcode': 'الباركود',
      'purchase_price': 'سعر الشراء',
      'sale_price': 'سعر البيع',
      'unit': 'الوحدة',
      'pieces': 'قطعة (pcs)',
      'kilogram': 'كيلوغرام (kg)',
      'liter': 'لتر',
      'meter': 'متر',
      'box': 'صندوق',
      'pack': 'عبوة',
      'opening_stock': 'المخزون الافتتاحي',
      'min_stock_threshold_optional': 'حد المخزون الأدنى (اختياري)',
      'alert_when_stock_below': 'تنبيه عندما يكون المخزون أقل من ذلك',
      'description_optional': 'الوصف (اختياري)',
      'item_description': 'وصف العنصر',
      'create_item': 'إنشاء عنصر',
      'no_stock_items': 'لا توجد عناصر مخزون',
      'start_by_adding_stock_item': 'ابدأ بإضافة أول عنصر مخزون',
      'low_stock': 'مخزون منخفض',
      'stock_value': 'قيمة المخزون',
      'stock_in': 'إدخال مخزون',
      'stock_out': 'إخراج مخزون',
      'stock_in_success': 'تمت إضافة المخزون بنجاح',
      'stock_out_success': 'تمت إزالة المخزون بنجاح',
      'confirm_stock_removal': 'تأكيد إزالة المخزون',
      'remove': 'إزالة',
      'remove_stock': 'إزالة مخزون',
      'add_stock': 'إضافة مخزون',
      'unit_price': 'سعر الوحدة',
      'purchase_price_per_unit': 'سعر الشراء للوحدة',
      'sale_price_per_unit': 'سعر البيع للوحدة',
      'quantity': 'الكمية',
      'enter_quantity': 'أدخل الكمية',
      'remarks_optional': 'ملاحظات (اختياري)',
      'required': 'مطلوب',
      'enter_amount': 'أدخل المبلغ',
      'create_first_invoice': 'أنشئ أول فاتورة للبدء',
      'share_invoice': 'مشاركة الفاتورة',
      'other_apps': 'تطبيقات أخرى',
      'total_amount': 'إجمالي المبلغ',
      'filter_invoices': 'تصفية الفواتير',
      'start_date': 'تاريخ البدء',
      'end_date': 'تاريخ الانتهاء',
      'select_date': 'اختر التاريخ',
      'all': 'الكل',
      'apply': 'تطبيق',
      'error_sharing_invoice': 'خطأ في مشاركة الفاتورة',
      'whatsapp_opened_attach_pdf': 'تم فتح واتساب. يرجى إرفاق ملف PDF يدوياً.',
      'customer': 'عميل',
      'customer_name': 'اسم العميل',
      'customer_created_successfully': 'تم إنشاء العميل بنجاح',
      'save_customer': 'حفظ العميل',
      'customer_required': 'العميل مطلوب لجميع الفواتير',
      'select_customer': 'اختر العميل',
      'search_customer': 'البحث عن عميل...',
      'no_customers_found': 'لم يتم العثور على عملاء',
      'no_results_found': 'لم يتم العثور على نتائج',
      'select_from_stock': 'اختر من المخزون',
      'select_stock_item': 'اختر عنصر المخزون',
      'no_stock_items_available':
          'لا توجد عناصر مخزون متاحة. أدخل تفاصيل العنصر يدوياً.',
      'or': 'أو',
      'price': 'السعر',
      'supplier': 'مورد',
      'supplier_name': 'اسم المورد',
      'add_supplier': 'إضافة مورد',
      'add_suppliers': 'إضافة موردين',
      'add_first_supplier': 'أضف أول مورد للبدء',
      'supplier_created_successfully': 'تم إنشاء المورد بنجاح',
      'save_supplier': 'حفظ المورد',
      'no_suppliers': 'لا يوجد موردون',
      'tax_amount': 'مبلغ الضريبة',
      'discount_amount': 'مبلغ الخصم',
      'manual_amount': 'المبلغ اليدوي',
      'manual_amount_required': 'يرجى إدخال مبلغ يدوي',
      'manual_mode_items_ignored':
          'سيتم تجاهل العناصر المضافة في وضع المبلغ اليدوي.',
      'items': 'العناصر',
      'add_item': 'إضافة عنصر',
      'no_items_added': 'لم تتم إضافة عناصر. انقر "إضافة عنصر" لإضافة عناصر.',
      'please_add_item': 'يرجى إضافة عنصر واحد على الأقل إلى الفاتورة',
      'please_fill_required_fields':
          'يرجى تعبئة جميع الحقول المطلوبة بشكل صحيح',
      'item_name_required': 'اسم العنصر مطلوب',
      'valid_quantity_required': 'الكمية الصحيحة مطلوبة',
      'valid_price_required': 'السعر الصحيح مطلوب',
      'select_from_stock_optional': 'اختر من المخزون (اختياري)',
      'or_enter_manually_below': 'أو أدخل يدويًا أدناه',
      'enter_manually': 'أدخل يدويًا',
      'insufficient_stock': 'المخزون غير كافٍ. المتاح',
      'cannot_add_item_insufficient_stock':
          'لا يمكن إضافة العنصر: المخزون غير كافٍ',
      'failed_to_add_item': 'فشل إضافة العنصر',
      'remove_item_confirm':
          'هل أنت متأكد أنك تريد إزالة "{item}" من هذه الفاتورة؟',
      'subtotal': 'المجموع الفرعي',
      'error_loading_pdf': 'خطأ في تحميل PDF',
      'failed_to_load_transactions': 'فشل تحميل المعاملات',
      'payment_recorded_successfully': 'تم تسجيل الدفع بنجاح',
      'failed_to_record_payment': 'فشل تسجيل الدفع',
      'current_balance': 'الرصيد الحالي',
      'outstanding_dues': 'المستحقات',
      'no_transactions_yet': 'لا توجد معاملات بعد',
      'credit_invoice': 'فاتورة آجل',
      'payment_received': 'تم استلام الدفع',
      'record_payment': 'تسجيل الدفع',
      'link_to_invoice_optional': 'ربط بالفاتورة (اختياري)',
      'select_invoice_or_general': 'اختر الفاتورة أو اتركها كدفعة عامة',
      'select_invoice_helper':
          'اختر فاتورة لربط هذه الدفعة أو اتركها فارغة كدفعة عامة',
      'general_payment': 'دفعة عامة (غير مرتبطة بفاتورة)',
      'unpaid': 'غير مدفوع',
      'enter_payment_amount': 'أدخل مبلغ الدفع',
      'please_enter_payment_amount': 'يرجى إدخال مبلغ الدفع',
      'please_enter_valid_amount': 'يرجى إدخال مبلغ صالح أكبر من 0',
      'record': 'تسجيل',
      'no_route_for': 'لا يوجد مسار لـ {route}',
      'phone_hint': '03XX XXXXXXX',
      'otp': 'OTP',
      'otp_hint': '123456',
      'bank_accounts': 'حسابات بنكية',
      'add_bank_account': 'إضافة حساب بنكي',
      'total_bank_balance': 'إجمالي رصيد البنك',
      'transfer': 'تحويل',
      'cash_to_bank': 'نقد إلى بنك',
      'bank_to_cash': 'بنك إلى نقد',
      'select_bank_account': 'اختر الحساب البنكي',
      'transfer_completed': 'تم التحويل بنجاح',
      'add_bank': 'إضافة بنك',
      'add_banks': 'إضافة بنوك',
      'manage_bank_balance': 'إدارة رصيد البنك',
      'bank_account_created_successfully': 'تم إنشاء الحساب البنكي بنجاح',
      'bank_name': 'اسم البنك',
      'bank_name_hint': 'بنك ABC',
      'account_number': 'رقم الحساب',
      'account_number_hint': '1234567890',
      'account_holder_name_optional': 'اسم صاحب الحساب (اختياري)',
      'account_holder_name_hint': 'جون دو',
      'branch_optional': 'الفرع (اختياري)',
      'branch_hint': 'الفرع الرئيسي',
      'ifsc_code_optional': 'رقم IBAN (اختياري)',
      'ifsc_code_hint': 'PK36SCBL0000001123456702',
      'account_type': 'نوع الحساب',
      'savings': 'توفير',
      'current': 'جاري',
      'opening_balance': 'الرصيد الافتتاحي',
      'add_account': 'إضافة حساب',
      'revoke_device': 'إلغاء الجهاز',
      'revoke_device_confirmation':
          'هل أنت متأكد من إلغاء هذا الجهاز؟ لن يتمكن بعد الآن من الوصول إلى حساب العمل هذا.',
      'revoke': 'إلغاء',
      'device_revoked_successfully': 'تم إلغاء الجهاز بنجاح',
      'failed_to_revoke_device': 'فشل إلغاء الجهاز: {error}',
      'paired_devices': 'الأجهزة المقترنة',
      'add_expense': 'إضافة مصروف',
      'expense_created_successfully': 'تم إنشاء المصروف بنجاح',
      'create_category': 'إنشاء فئة',
      'expense_category': 'فئة المصروف',
      'payment_mode': 'طريقة الدفع',
      'bank': 'بنك',
      'create_expense_category': 'إنشاء فئة مصروف',
      'category_name': 'اسم الفئة',
      'category_name_hint': 'مثال: لوازم مكتبية، سفر، خدمات',
      'category_description_hint': 'تفاصيل إضافية عن هذه الفئة',
      'category_created_successfully': 'تم إنشاء الفئة بنجاح',
      'security': 'الأمان',
      'appearance': 'المظهر',
      'data_management': 'إدارة البيانات',
      'about': 'حول',
      'legal': 'قانوني',
      'app_lock': 'قفل التطبيق',
      'require_pin_to_unlock': 'يتطلب رقم PIN لفتح التطبيق',
      'biometric_authentication': 'المصادقة البيومترية',
      'use_fingerprint_or_face_id': 'استخدم البصمة أو التعرف على الوجه',
      'theme': 'السمة',
      'system': 'النظام',
      'light': 'فاتح',
      'dark': 'داكن',
      'currency': 'العملة',
      'clear_cache': 'مسح ذاكرة التخزين المؤقت',
      'clear_cached_data_and_images': 'مسح البيانات والصور المخزنة مؤقتًا',
      'export_data': 'تصدير البيانات',
      'export_business_data': 'تصدير بيانات عملك',
      'app_version': 'إصدار التطبيق',
      'privacy_policy': 'سياسة الخصوصية',
      'terms_of_service': 'شروط الخدمة',
      'logout_confirm_message': 'هل أنت متأكد أنك تريد تسجيل الخروج؟',
      'app_lock_enabled': 'تم تفعيل قفل التطبيق',
      'app_lock_disabled': 'تم تعطيل قفل التطبيق',
      'enter_pin_to_disable_app_lock': 'أدخل PIN لتعطيل قفل التطبيق',
      'biometric_not_available': 'المصادقة البيومترية غير متاحة على هذا الجهاز',
      'enable_biometric_authentication': 'تفعيل المصادقة البيومترية',
      'set_pin': 'تعيين PIN',
      'enter_pin': 'أدخل PIN من 4 أرقام',
      'pin_hint': '0000',
      'confirm_pin': 'تأكيد PIN',
      'pins_do_not_match': 'رمزا PIN غير متطابقين',
      'incorrect_pin': 'رمز PIN غير صحيح',
      'add_bank_account_to_pay_by_bank': 'أضف حساباً بنكياً للدفع عبر البنك',
      'walk_in_customer': 'عميل عابر',
      'update_available_title': 'تحديث متوفر',
      'update_available_body': 'الإصدار {version} جاهز للتثبيت.',
      'update_required_title': 'التحديث مطلوب',
      'update_required_body': 'هذا الإصدار لم يعد مدعومًا. حدّث إلى الإصدار {version} لمتابعة استخدام التطبيق.',
      'update_later': 'لاحقًا',
      'update_downloading': 'جارٍ تنزيل التحديث… {percent}%',
      'update_failed': 'تعذّر تنزيل التحديث. تحقق من الاتصال وحاول مرة أخرى.',
      'update_install_hint': 'سيطلب أندرويد التأكيد. في المرة الأولى، اسمح بالتثبيت من Enshaal Khata.',
      'web_update_title': 'إصدار جديد متوفر',
      'web_update_body': 'أعد التحميل لاستخدام أحدث إصدار.',
      'reload': 'إعادة التحميل',
      'ios_install_title': 'ثبّت التطبيق على iPhone',
      'ios_install_body': 'في Safari اضغط مشاركة (داخل قائمة ⋯ في أجهزة iPhone الأحدث)، ثم اختر إضافة إلى الشاشة الرئيسية.',
      'got_it': 'حسنًا',
      'customer_required_for_credit': 'اختر عميلاً للبيع الآجل',
      'pin_locked_wait':
          'أرقام PIN خاطئة كثيرة. حاول مرة أخرى بعد {seconds} ثانية.',
      'not_enough_cash': 'النقد المتوفر غير كافٍ',
      'cash_will_go_negative':
          'النقد المتوفر {balance}. دفع {amount} نقداً سيترك {after}. هل تريد التسجيل على أي حال؟',
      'record_anyway': 'سجّل على أي حال',
      'net_sales': 'صافي المبيعات',
      'edit_customer': 'تعديل العميل',
      'edit_supplier': 'تعديل المورد',
      'delete_supplier': 'حذف المورد',
      'delete_contact_confirm':
          'حذف {name}؟ يُحفظ سجله ويمكنك استعادته لاحقاً.',
      'settle_balance_before_delete':
          'سوِّ الرصيد مع {name} قبل الحذف.',
      'sync_before_edit':
          'هذا الإدخال محفوظ على هذا الهاتف فقط. زامِن أولاً ثم عدّله.',
      'archived': 'المحذوفة',
      'restore': 'استعادة',
      'show_deleted': 'عرض المحذوفة',
      'restored': 'تمت الاستعادة',
      'no_deleted_contacts': 'لا توجد جهات اتصال محذوفة. تظهر هنا أي جهة اتصال تحذفها ويمكن استعادتها.',
      'syncing_before_sign_out': 'جارٍ حفظ تغييراتك على الخادم...',
      'unsynced_changes_will_be_lost':
          '{count} من التغييرات على هذا الجهاز لم تصل إلى الخادم. تسجيل الخروج يحذفها.',
      'sign_out_anyway': 'تسجيل الخروج على أي حال',
      'stock_value_at_cost': 'قيمة المخزون بسعر التكلفة',
      'at_sale_price': 'بسعر البيع',
      'expected_margin': 'الهامش المتوقع',
      'staff_salaries': 'رواتب الموظفين',
      'cash_sales': 'المبيعات النقدية',
      'credit_sales': 'المبيعات الآجلة',
      'discounts_given': 'الخصومات الممنوحة',
      'tax_collected_not_income': 'الضريبة المحصلة (ليست دخلاً)',
      'profit_needs_connection':
          'يحتاج الربح إلى تكلفة البضاعة المباعة والرواتب، وتُحمّل عند الاتصال بالإنترنت.',
      'set': 'تعيين',
      'verify': 'تحقق',
      'language_updated': 'تم تحديث اللغة',
      'theme_updated': 'تم تحديث المظهر',
      'currency_updated': 'تم تحديث العملة. سيعكس شعار التطبيق التغيير.',
      'clear_cache_message':
          'سيؤدي هذا إلى مسح كل البيانات المخزنة مؤقتًا. ستحتاج إلى المزامنة مرة أخرى. هل تريد المتابعة؟',
      'cache_cleared_successfully': 'تم مسح ذاكرة التخزين المؤقت بنجاح',
      'data_export_coming_soon': 'ميزة تصدير البيانات قادمة قريبًا',
      'clear': 'مسح',
      'add_staff': 'إضافة موظف',
      'staff_member_created_successfully': 'تم إنشاء الموظف بنجاح',
      'role': 'المنصب',
      'record_salary': 'تسجيل الراتب',
      'salary_recorded_successfully': 'تم تسجيل الراتب بنجاح',
      'select_staff': 'اختر الموظف',
      'purchase_recorded_successfully': 'تم تسجيل الشراء بنجاح',
      'record_purchase': 'تسجيل شراء',
      'record_purchase_for': 'تسجيل شراء - {supplier}',
      'purchase_amount': 'مبلغ الشراء',
      'manage_purchases': 'إدارة المشتريات',
      'resolve_sync_conflicts': 'حل تعارضات المزامنة',
      'all_conflicts_resolved_successfully': 'تم حل جميع التعارضات بنجاح',
      'this_field': 'هذا الحقل',
      'field_is_required': '{field} مطلوب',
      'invalid_phone_number_format': 'تنسيق رقم الهاتف غير صالح',
      'phone_digits_only': 'يجب أن يحتوي رقم الهاتف على أرقام فقط',
      'otp_required': 'رمز OTP مطلوب',
      'otp_must_be_6_digits': 'يجب أن يتكون رمز OTP من 6 أرقام',
      'otp_digits_only': 'يجب أن يحتوي رمز OTP على أرقام فقط',
      'pin_required': 'رقم PIN مطلوب',
      'pin_must_be_4_digits': 'يجب أن يتكون رقم PIN من 4 أرقام',
      'pin_digits_only': 'يجب أن يحتوي رقم PIN على أرقام فقط',
      'email_required': 'البريد الإلكتروني مطلوب',
      'invalid_email_address': 'يرجى إدخال بريد إلكتروني صالح',
      'amount_required': 'المبلغ مطلوب',
      'invalid_amount': 'يرجى إدخال مبلغ صالح',
      'amount_must_be_greater_than_zero': 'يجب أن يكون المبلغ أكبر من 0',
      'quantity_required': 'الكمية مطلوبة',
      'invalid_quantity': 'يرجى إدخال كمية صالحة',
      'quantity_must_be_greater_than_zero': 'يجب أن تكون الكمية أكبر من 0',
      'field_must_be_at_least': 'يجب أن يكون {field} على الأقل {min} أحرف',
      'field_must_be_at_most': 'يجب أن يكون {field} على الأكثر {max} أحرف',
      'field_cannot_be_negative': 'لا يمكن أن يكون {field} سالبًا',
      'no_bank_accounts': 'لا توجد حسابات بنكية',
      'add_first_bank_account': 'أضف أول حساب بنكي لك',
      'no_devices': 'لا توجد أجهزة',
      'unknown_device': 'جهاز غير معروف',
      'sign_in_to_add_device':
          'سجّل الدخول ببريدك الإلكتروني على هاتف آخر لإضافته هنا.',
      'active': 'نشط',
      'inactive': 'غير نشط',
      'last_sync': 'آخر مزامنة',
      'no_categories_available': 'لا توجد فئات متاحة.',
      'no_expenses': 'لا توجد مصروفات',
      'start_tracking_expenses': 'ابدأ بتتبع مصروفات عملك',
      'expense': 'مصروف',
      'items_optional': 'العناصر (اختياري)',
      'no_items_added_for_purchase':
          'لم تتم إضافة عناصر. يمكنك إضافة عناصر أو تسجيل المبلغ الإجمالي فقط.',
      'failed_to_record_purchase': 'فشل تسجيل الشراء',
      'current_stock': 'المخزون الحالي',
      'from': 'من',
      'purchase': 'شراء',
      'payment_made': 'تم الدفع',
      'no_staff_members': 'لا يوجد موظفون',
      'add_first_staff_member': 'أضف أول موظف لك',
      'staff_name': 'اسم الموظف',
      'name_hint': 'الاسم الكامل',
      'role_optional': 'الدور (اختياري)',
      'role_hint': 'مدير، مندوب مبيعات، إلخ.',
      'phone_optional': 'الهاتف (اختياري)',
      'email': 'البريد الإلكتروني',
      'email_hint': 'البريد الإلكتروني',
      'address_hint': 'الشارع، المنطقة، المدينة',
      'supplier_name_hint': 'اسم المورد',
      'customer_name_hint': 'اسم العميل',
      'sync_conflicts_detected': 'تم اكتشاف تعارضات المزامنة',
      'sync_conflicts_description':
          'يحتوي الخادم على إصدارات أحدث من هذه العناصر. اختر النسخة التي تريد الاحتفاظ بها لكل تعارض.',
      'no_conflicts_to_resolve': 'لا توجد تعارضات للحل',
      'resolve_all_conflicts': 'حل جميع التعارضات',
      'failed_to_resolve_conflicts': 'فشل حل التعارضات: {error}',
      'id_label': 'المعرّف: {id}',
      'server_version': 'إصدار الخادم',
      'your_version': 'إصدارك',
      'updated': 'تم التحديث',
      'closing_balance': 'الرصيد الختامي',
      'total_inflow': 'إجمالي التدفق الداخل',
      'total_outflow': 'إجمالي التدفق الخارج',
      'net_cash_flow': 'صافي التدفق النقدي',
      'transactions': 'المعاملات',
      'no_transactions_found': 'لم يتم العثور على معاملات',
      'total_expenses': 'إجمالي المصروفات',
      'by_category': 'حسب الفئة',
      'uncategorized': 'غير مصنف',
      'percent_of_total': '{percent}% من الإجمالي',
      'daily_breakdown': 'تفصيل يومي',
      'total_items': 'إجمالي العناصر',
      'total_value': 'القيمة الإجمالية',
      'out_of_stock': 'نفاد المخزون',
      'low_stock_items_title': 'عناصر مخزون منخفض',
      'all_items': 'جميع العناصر',
      'current_label': 'حالي',
      'min_label': 'الحد الأدنى',
      'stock_label': 'المخزون',
      'total_revenue': 'إجمالي الإيرادات',
      'net_profit_loss': 'صافي الربح / الخسارة',
      'profit_margin_label': 'هامش الربح: {percent}%',
      'revenue_breakdown': 'تفصيل الإيرادات',
      'expense_breakdown': 'تفصيل المصروفات',
      'average_order_value': 'متوسط قيمة الطلب',
      'period_breakdown': 'تفصيل {period}',
      'cash_label': 'نقد',
      'credit_label': 'آجل',
      'invoice_count': '{count} فاتورة',
      'daily': 'يومي',
      'weekly': 'أسبوعي',
      'monthly': 'شهري',
      'week_of': 'أسبوع',
      'reminder_resolved': 'تم حل التذكير',
      'failed_to_resolve_reminder': 'فشل حل التذكير: {error}',
      'no_reminders': 'لا توجد تذكيرات',
      'all_reminders_resolved': 'تم حل جميع التذكيرات',
      'unknown': 'غير معروف',
      'customer_credit': 'ائتمان العميل',
      'supplier_payment': 'دفعة المورد',
      'customer_payment': 'دفعة العميل',
      'salary': 'الراتب',
      'due_date': 'تاريخ الاستحقاق',
      'summary': 'ملخص',
      'stock_gone': 'المخزون المباع',
      'stock_left': 'المخزون المتبقي',
      'sales': 'المبيعات',
      'gross_profit': 'إجمالي الربح',
      'sales_revenue': 'إيرادات المبيعات',
      'cogs': 'تكلفة البضاعة المباعة',
      'gross_margin_percent': 'هامش الربح %',
      'kpi': 'المؤشر',
      'value': 'القيمة',
      'metric': 'المقياس',
      'invoice_wise_stock_gone': 'المبيعات حسب الفاتورة',
      'customer_wise_breakdown': 'التفصيل حسب العميل',
      'profit_loss_summary': 'ملخص الربح والخسارة',
      'no_invoice_sales_in_range': 'لا توجد مبيعات فواتير في الفترة المحددة',
      'no_customer_sales_in_range': 'لا توجد مبيعات عملاء في الفترة المحددة',
      'period_label': 'الفترة: {period} ({days} أيام)',
      'remaining_stock_snapshot': 'لقطة المخزون المتبقي',
      'left_qty': 'الكمية المتبقية',
      'qty_label': 'الكمية',
      'unknown_customer': 'عميل غير معروف',
      'this_week': 'هذا الأسبوع',
      'last_3_months': 'آخر 3 أشهر',
      'report_shared_successfully': 'تمت مشاركة التقرير بنجاح.',
      'report_ready_to_share': 'التقرير جاهز للمشاركة.',
      'unable_to_share_report': 'تعذر مشاركة التقرير. يرجى المحاولة مرة أخرى.',
      'unable_to_generate_report_pdf':
          'تعذر إنشاء التقرير. يرجى المحاولة مرة أخرى.',
      'unable_to_load_pdf_friendly': 'تعذر تحميل PDF. يرجى المحاولة لاحقاً.',
      'page_x_of_y': 'صفحة {current} من {total}',
      'generated_by': 'تم الإنشاء بواسطة',
      'failed_to_send_otp': 'تعذر إرسال رمز التحقق. يرجى المحاولة مرة أخرى.',
      'failed_to_verify_otp':
          'تعذر التحقق من الرمز. يرجى التحقق من الرمز والمحاولة مرة أخرى.',
      'failed_to_refresh_token':
          'انتهت صلاحية الجلسة. يرجى تسجيل الدخول مرة أخرى.',
      'failed_to_set_pin': 'تعذر تعيين PIN. يرجى المحاولة مرة أخرى.',
      'failed_to_verify_pin': 'تعذر التحقق من PIN. يرجى المحاولة مرة أخرى.',
      'failed_to_create_invoice':
          'تعذر إنشاء الفاتورة. يرجى المحاولة مرة أخرى.',
      'failed_to_load_invoices': 'تعذر تحميل الفواتير. يرجى المحاولة مرة أخرى.',
      'failed_to_download_pdf': 'تعذر تنزيل PDF. يرجى المحاولة مرة أخرى.',
      'unexpected_error_occurred': 'حدث خطأ ما. يرجى المحاولة مرة أخرى.',
      'invalid_phone_number': 'يرجى إدخال رقم هاتف صالح.',
      'invalid_otp_code':
          'الرمز غير صالح أو منتهي الصلاحية. يرجى المحاولة مرة أخرى.',
      'no_internet_connection':
          'لا يوجد اتصال بالإنترنت. يرجى التحقق والمحاولة مرة أخرى.',
      'team_and_roles': 'الفريق والأدوار',
      'roles': 'الأدوار',
      'team': 'الفريق',
      'team_users': 'أعضاء الفريق',
      'create_role': 'إنشاء دور',
      'add_team_user': 'إضافة عضو',
      'change_role': 'تغيير الدور',
      'role_name': 'اسم الدور',
      'role_name_hint': 'بائع / محاسب / أمين مخزن',
      'role_name_required': 'اسم الدور مطلوب',
      'name_phone_role_required': 'الاسم والهاتف والدور مطلوبة',
      'name_email_role_required': 'الاسم والبريد الإلكتروني والدور مطلوبة',
      'select_role': 'اختر دوراً',
      'no_roles_created_yet': 'لم يتم إنشاء أي أدوار بعد',
      'no_team_users_yet': 'لا يوجد أعضاء فريق بعد',
      'create_at_least_one_role': 'أنشئ دوراً واحداً على الأقل أولاً',
      'permissions_count': '{count} صلاحيات',
      'role_with_value': 'الدور: {role}',
      'role_created': 'تم إنشاء الدور',
      'team_user_added': 'تمت إضافة العضو',
      'team_user_updated': 'تم تحديث العضو',
      'unable_to_create_role': 'تعذر إنشاء الدور. يرجى المحاولة مرة أخرى.',
      'unable_to_add_team_user': 'تعذر إضافة العضو. يرجى المحاولة مرة أخرى.',
      'unable_to_update_team_user': 'تعذر تحديث العضو. يرجى المحاولة مرة أخرى.',
      'unable_to_load_team_access':
          'تعذر تحميل صلاحيات الفريق. يرجى المحاولة مرة أخرى.',
      'update': 'تحديث',
      'status': 'الحالة',
      'previous_balance': 'الرصيد السابق',
      'new_balance': 'الرصيد الجديد',
      'payment_history': 'سجل الدفعات',
      'receipt': 'إيصال',
      'amount_received': 'المبلغ المستلم',
      'received_now': 'تم استلامه الآن',
      'payment_method': 'الطريقة',
      'against_invoice': 'مقابل الفاتورة',
      'cash_payment': 'نقد',
      'bank_transfer': 'تحويل بنكي',
      'cheque': 'شيك',
      'statement': 'كشف الحساب',
      'this_quarter': 'هذا الربع',
      'last_quarter': 'الربع الماضي',
      'debit': 'مدين',
      'credit_column': 'دائن',
      'period_word': 'الفترة',
      'all_time': 'جميع الأوقات',
      'partially_paid': 'مدفوع جزئياً',
      'amount_in_words': 'المبلغ كتابةً',
      'thank_you_for_business': 'شكراً لتعاملكم معنا',
      'balance_due': 'الرصيد المستحق',
      'top_customers': 'أبرز العملاء',
      'top_items': 'أبرز الأصناف',
      'payment_mode_split': 'توزيع طرق الدفع',
      'invoices_count': 'الفواتير',
      'last_sale': 'آخر عملية بيع',
      'rupees_only_suffix': 'فقط',
      'rate': 'السعر',
      'item_no': '#',
    },
  };

  /// The keys that [languageCode] has its own text for.
  @visibleForTesting
  static Set<String> keysFor(String languageCode) =>
      _localizedValues[languageCode]?.keys.toSet() ?? const {};

  /// Falls back to English, so a string missing from one language never
  /// shows its raw key.
  String translate(String key) {
    return _localizedValues[locale.languageCode]?[key] ??
        _localizedValues['en']![key] ??
        key;
  }

  // Getters for common translations
  String get appName => translate('app_name');
  String get login => translate('login');
  String get phone => translate('phone');
  String get sendOtp => translate('send_otp');
  String get verifyOtp => translate('verify_otp');
  String get dashboard => translate('dashboard');
  String get cash => translate('cash_feature');
  String get stock => translate('stock');
  String get invoices => translate('invoices');
  String get customers => translate('customers');
  String get suppliers => translate('suppliers');
  String get expenses => translate('expenses');
  String get staff => translate('staff');
  String get banks => translate('banks');
  String get reports => translate('reports');
  String get report => translate('report');
  String get setDate => translate('set_date');
  String get sms => translate('sms');
  String get entries => translate('entries');
  String get entryDetail => translate('entry_detail');
  String get runningBalance => translate('running_balance');
  String get search => translate('search');
  String get filterCustomRange => translate('filter_custom_range');
  String get filterThisYear => translate('filter_this_year');
  String get filterLastTwoMonths => translate('filter_last_two_months');
  String get filterThisMonth => translate('filter_this_month');
  String get filterToday => translate('filter_today');
  String get filterAll => translate('filter_all');
  String get searchCustomers => translate('search_customers');
  String get youGave => translate('you_gave');
  String get youGot => translate('you_got');
  String get youWillGet => translate('you_will_get');
  String get youWillGive => translate('you_will_give');
  String get settledUp => translate('settled_up');
  String get thisDevice => translate('this_device');

  /// A built-in role's display name; custom role names pass through.
  String legacyRoleName(String role) => switch (role) {
        'owner' => translate('role_owner'),
        'manager' => translate('role_manager'),
        'staff' => staff,
        _ => role,
      };
  String get accessNone => translate('access_none');
  String get accessView => translate('access_view');
  String get accessEdit => translate('access_edit');
  String get accessManage => translate('access_manage');
  String get area => translate('area');
  String get city => translate('city');
  String get accessTitle => translate('access_title');
  String get noPermissionSection => translate('no_permission_section');
  String get noBackupsFound => translate('no_backups_found');
  String get restoreBackup => translate('restore_backup');
  String get restoreBackupConfirm => translate('restore_backup_confirm');
  String get selectBackup => translate('select_backup');
  String get restoreBackupSubtitle => translate('restore_backup_subtitle');
  String get customerAccessRestricted => translate('customer_access_restricted');
  String get supplierAccessRestricted => translate('supplier_access_restricted');
  String get bankAccessRestricted => translate('bank_access_restricted');
  String get settingPin => translate('setting_pin');
  String get noModulesForRole => translate('no_modules_for_role');
  String get teamAccess => translate('team_access');
  String get noActiveStockAlerts => translate('no_active_stock_alerts');
  String get stockAlerts => translate('stock_alerts');
  String get stockAlertResolved => translate('stock_alert_resolved');
  String get alerts => translate('alerts');
  String get reminderSmsSent => translate('reminder_sms_sent');
  String get phoneNumberMissing => translate('phone_number_missing');
  String get unableToOpenWhatsapp => translate('unable_to_open_whatsapp');
  String get sendSms => translate('send_sms');
  String get deleteItemTitle => translate('delete_item_title');
  String get editPayment => translate('edit_payment');
  String get deleteCustomer => translate('delete_customer');
  String get deleteCustomerConfirm => translate('delete_customer_confirm');
  String get deletingCustomer => translate('deleting_customer');
  String get customerDeletedSuccessfully =>
      translate('customer_deleted_successfully');
  String get failedToDeleteCustomer => translate('failed_to_delete_customer');
  String get customerNameAlreadyExists => translate('customer_name_exists');
  String get featureComingSoon => translate('feature_coming_soon');
  String get add => translate('add');
  String get create => translate('create');
  String get save => translate('save');
  String get cancel => translate('cancel');
  String get delete => translate('delete');
  String get edit => translate('edit');
  String get name => translate('name');
  String get amount => translate('amount');
  String get date => translate('date');
  String get description => translate('description');
  String get total => translate('total');
  String get balance => translate('balance');
  String get hideBalance => translate('hide_balance');
  String get showBalance => translate('show_balance');
  String get noData => translate('no_data');
  String get loading => translate('loading');
  String get error => translate('error');
  String get somethingWentWrong => translate('something_went_wrong');
  String get requestTimedOut => translate('request_timed_out');
  String get success => translate('success');
  String get reminders => translate('reminders');
  String get devices => translate('devices');
  String get settings => translate('settings');
  String get logout => translate('logout');
  String get welcomeBack => translate('welcome_back');
  String get manageBusiness => translate('manage_business');
  String get cashBalance => translate('cash_balance');
  String get totalSales => translate('total_sales');
  String get quickActions => translate('quick_actions');
  String get addTransaction => translate('add_transaction');
  String get noTransactions => translate('no_transactions');
  String get todaysBalance => translate('todays_balance');
  String get startByAddingCashTransaction =>
      translate('start_by_adding_cash_transaction');
  String get addCustomer => translate('add_customer');
  String get addFirstCustomer => translate('add_first_customer');
  String get transactionType => translate('transaction_type');
  String get transactionCreatedSuccessfully =>
      translate('transaction_created_successfully');
  String get additionalNotes => translate('additional_notes');
  String get exampleSalesPurchase => translate('example_sales_purchase');
  String get switchBusiness => translate('switch_business');
  String get createNewBusiness => translate('create_new_business');
  String get selectBusiness => translate('select_business');
  String get dateRange => translate('date_range');
  String get salesReport => translate('sales_report');
  String get cashFlowReport => translate('cash_flow_report');
  String get expenseReport => translate('expense_report');
  String get stockReport => translate('stock_report');
  String get profitLossReport => translate('profit_loss_report');
  String get stockManagement => translate('stock_management');
  String get addStockItem => translate('add_stock_item');
  String get stockItemCreatedSuccessfully =>
      translate('stock_item_created_successfully');
  String get editStockItem => translate('edit_stock_item');
  String get profileAndBusiness => translate('profile_and_business');
  String get yourName => translate('your_name');
  String get nameSaved => translate('name_saved');
  String get notSet => translate('not_set');
  String get businessDetails => translate('business_details');
  String get businessDetailsSaved => translate('business_details_saved');
  String get businessPhoneFixed => translate('business_phone_fixed');
  String get timeZone => translate('time_zone');
  String get timeZoneHelp => translate('time_zone_help');
  String get stockItemUpdated => translate('stock_item_updated');
  String get stockQuantityEditHint => translate('stock_quantity_edit_hint');
  String get itemName => translate('item_name');
  String get enterItemName => translate('enter_item_name');
  String get skuOptional => translate('sku_optional');
  String get skuCode => translate('sku_code');
  String get barcodeOptional => translate('barcode_optional');
  String get barcode => translate('barcode');
  String get purchasePrice => translate('purchase_price');
  String get salePrice => translate('sale_price');
  String get unit => translate('unit');
  String get pieces => translate('pieces');
  String get kilogram => translate('kilogram');
  String get liter => translate('liter');
  String get meter => translate('meter');
  String get box => translate('box');
  String get pack => translate('pack');
  String get openingStock => translate('opening_stock');
  String get minStockThresholdOptional =>
      translate('min_stock_threshold_optional');
  String get alertWhenStockBelow => translate('alert_when_stock_below');
  String get descriptionOptional => translate('description_optional');
  String get itemDescription => translate('item_description');
  String get createItem => translate('create_item');
  String get noStockItems => translate('no_stock_items');
  String get startByAddingStockItem => translate('start_by_adding_stock_item');
  String get lowStock => translate('low_stock');
  String get stockValue => translate('stock_value');
  String get stockIn => translate('stock_in');
  String get stockOut => translate('stock_out');
  String get stockInSuccess => translate('stock_in_success');
  String get stockOutSuccess => translate('stock_out_success');
  String get confirmStockRemoval => translate('confirm_stock_removal');
  String get remove => translate('remove');
  String get removeStock => translate('remove_stock');
  String get addStock => translate('add_stock');
  String get unitPrice => translate('unit_price');
  String get purchasePricePerUnit => translate('purchase_price_per_unit');
  String get salePricePerUnit => translate('sale_price_per_unit');
  String get quantity => translate('quantity');
  String get enterQuantity => translate('enter_quantity');
  String get remarksOptional => translate('remarks_optional');
  String get required => translate('required');
  String get enterAmount => translate('enter_amount');
  String get createFirstInvoice => translate('create_first_invoice');
  String get shareInvoice => translate('share_invoice');
  String get otherApps => translate('other_apps');
  String get totalAmount => translate('total_amount');
  String get filterInvoices => translate('filter_invoices');
  String get startDate => translate('start_date');
  String get endDate => translate('end_date');
  String get selectDate => translate('select_date');
  String get all => translate('all');
  String get apply => translate('apply');
  String get errorSharingInvoice => translate('error_sharing_invoice');
  String get whatsappOpenedAttachPdf => translate('whatsapp_opened_attach_pdf');
  String get customer => translate('customer');
  String get customerName => translate('customer_name');
  String get customerCreatedSuccessfully =>
      translate('customer_created_successfully');
  String get saveCustomer => translate('save_customer');
  String get customerRequired => translate('customer_required');
  String get selectCustomer => translate('select_customer');
  String get searchCustomer => translate('search_customer');
  String get noCustomersFound => translate('no_customers_found');
  String get noResultsFound => translate('no_results_found');
  String get supplier => translate('supplier');
  String get supplierName => translate('supplier_name');
  String get addSupplier => translate('add_supplier');
  String get addFirstSupplier => translate('add_first_supplier');
  String get supplierCreatedSuccessfully =>
      translate('supplier_created_successfully');
  String get saveSupplier => translate('save_supplier');
  String get noSuppliers => translate('no_suppliers');
  String get taxAmount => translate('tax_amount');
  String get discountAmount => translate('discount_amount');
  String get manualAmount => translate('manual_amount');
  String get manualAmountRequired => translate('manual_amount_required');
  String get manualModeItemsIgnored => translate('manual_mode_items_ignored');
  String get items => translate('items');
  String get addItem => translate('add_item');
  String get noItemsAdded => translate('no_items_added');
  String get pleaseAddItem => translate('please_add_item');
  String get pleaseFillRequiredFields =>
      translate('please_fill_required_fields');
  String get itemNameRequired => translate('item_name_required');
  String get validQuantityRequired => translate('valid_quantity_required');
  String get validPriceRequired => translate('valid_price_required');
  String get selectFromStockOptional => translate('select_from_stock_optional');
  String get selectFromStock => translate('select_from_stock');
  String get selectStockItem => translate('select_stock_item');
  String get noStockItemsAvailable => translate('no_stock_items_available');
  String get or => translate('or');
  String get price => translate('price');
  String get orEnterManuallyBelow => translate('or_enter_manually_below');
  String get enterManually => translate('enter_manually');
  String get insufficientStock => translate('insufficient_stock');
  String get cannotAddItemInsufficientStock =>
      translate('cannot_add_item_insufficient_stock');
  String get failedToAddItem => translate('failed_to_add_item');
  String get removeItemConfirm => translate('remove_item_confirm');
  String get subtotal => translate('subtotal');
  String get errorLoadingPdf => translate('error_loading_pdf');
  String get languageSettings => translate('language_settings');
  String get selectLanguage => translate('select_language');
  String get english => translate('english');
  String get urdu => translate('urdu');
  String get arabic => translate('arabic');
  String get businessName => translate('business_name');
  String get emailOptional => translate('email_optional');
  String get addressOptional => translate('address_optional');
  String get businessType => translate('business_type');
  String get customBusinessType => translate('custom_business_type');
  String get languagePreference => translate('language_preference');
  String get maxDevices => translate('max_devices');
  String get creating => translate('creating');
  String get createBusiness => translate('create_business');
  String get pleaseEnterCustomBusinessType =>
      translate('please_enter_custom_business_type');
  String get retailShop => translate('retail_shop');
  String get wholesale => translate('wholesale');
  String get services => translate('services');
  String get manufacturing => translate('manufacturing');
  String get restaurantFood => translate('restaurant_food');
  String get other => translate('other');
  String get welcomeToEnshaalKhata => translate('welcome_to_enshaal_khata');
  String get manageBusinessEasily => translate('manage_business_easily');
  String get getStarted => translate('get_started');
  String get otpInfo => translate('otp_info');
  String get otpSentSuccessfully => translate('otp_sent_successfully');
  String get resendOtp => translate('resend_otp');
  String get resendIn => translate('resend_in');
  String get seconds => translate('seconds');
  String get enterVerificationCode => translate('enter_verification_code');
  String get weSentCodeTo => translate('we_sent_code_to');
  String get verificationCode => translate('verification_code');
  String get didntReceiveCode => translate('didnt_receive_code');
  String get home => translate('home');
  String get more => translate('more');
  String get overview => translate('overview');
  String get cashIn => translate('cash_in');
  String get cashOut => translate('cash_out');
  String get inLabel => translate('in_label');
  String get outLabel => translate('out_label');
  String get synced => translate('synced');
  String get pending => translate('pending');
  String get failed => translate('failed');
  String get offline => translate('offline');
  String get online => translate('online');
  String get syncStatus => translate('sync_status');
  String get syncNow => translate('sync_now');
  String get retryFailed => translate('retry_failed');
  String get offlineDataMayBeIncomplete =>
      translate('offline_data_may_be_incomplete');
  String get onlineRequired => translate('online_required');
  String get management => translate('management');
  String get item => translate('item');
  String get transaction => translate('transaction');
  String get type => translate('type');
  String get optional => translate('optional');
  String get source => translate('source');
  String get remarks => translate('remarks');
  String get failedToLoadData => translate('failed_to_load_data');
  String get retry => translate('retry');
  String get failedToLoadTransactions =>
      translate('failed_to_load_transactions');
  String get paymentRecordedSuccessfully =>
      translate('payment_recorded_successfully');
  String get failedToRecordPayment => translate('failed_to_record_payment');
  String get currentBalance => translate('current_balance');
  String get outstandingDues => translate('outstanding_dues');
  String get noTransactionsYet => translate('no_transactions_yet');
  String get creditInvoice => translate('credit_invoice');
  String get paymentReceived => translate('payment_received');
  String get recordPayment => translate('record_payment');
  String get linkToInvoiceOptional => translate('link_to_invoice_optional');
  String get selectInvoiceOrGeneral => translate('select_invoice_or_general');
  String get selectInvoiceHelper => translate('select_invoice_helper');
  String get generalPayment => translate('general_payment');
  String get unpaid => translate('unpaid');
  String get enterPaymentAmount => translate('enter_payment_amount');
  String get pleaseEnterPaymentAmount =>
      translate('please_enter_payment_amount');
  String get pleaseEnterValidAmount => translate('please_enter_valid_amount');
  String get record => translate('record');
  String get noRouteFor => translate('no_route_for');
  String get phoneHint => translate('phone_hint');
  String get otp => translate('otp');
  String get otpHint => translate('otp_hint');
  String get bankAccounts => translate('bank_accounts');
  String get addBankAccount => translate('add_bank_account');
  String get totalBankBalance => translate('total_bank_balance');
  String get transfer => translate('transfer');
  String get cashToBank => translate('cash_to_bank');
  String get bankToCash => translate('bank_to_cash');
  String get selectBankAccount => translate('select_bank_account');
  String get transferCompleted => translate('transfer_completed');
  String get bankAccountCreatedSuccessfully =>
      translate('bank_account_created_successfully');
  String get bankName => translate('bank_name');
  String get bankNameHint => translate('bank_name_hint');
  String get accountNumber => translate('account_number');
  String get accountNumberHint => translate('account_number_hint');
  String get accountHolderNameOptional =>
      translate('account_holder_name_optional');
  String get accountHolderNameHint => translate('account_holder_name_hint');
  String get branchOptional => translate('branch_optional');
  String get branchHint => translate('branch_hint');
  String get ifscCodeOptional => translate('ifsc_code_optional');
  String get ifscCodeHint => translate('ifsc_code_hint');
  String get accountType => translate('account_type');
  String get savings => translate('savings');
  String get current => translate('current');
  String get openingBalance => translate('opening_balance');
  String get addAccount => translate('add_account');
  String get revokeDevice => translate('revoke_device');
  String get revokeDeviceConfirmation =>
      translate('revoke_device_confirmation');
  String get revoke => translate('revoke');
  String get deviceRevokedSuccessfully =>
      translate('device_revoked_successfully');
  String get failedToRevokeDevice => translate('failed_to_revoke_device');
  String get pairedDevices => translate('paired_devices');
  String get addExpense => translate('add_expense');
  String get expenseCreatedSuccessfully =>
      translate('expense_created_successfully');
  String get createCategory => translate('create_category');
  String get expenseCategory => translate('expense_category');
  String get paymentMode => translate('payment_mode');
  String get bank => translate('bank');
  String get createExpenseCategory => translate('create_expense_category');
  String get categoryName => translate('category_name');
  String get categoryNameHint => translate('category_name_hint');
  String get categoryDescriptionHint => translate('category_description_hint');
  String get categoryCreatedSuccessfully =>
      translate('category_created_successfully');
  String get security => translate('security');
  String get appearance => translate('appearance');
  String get dataManagement => translate('data_management');
  String get about => translate('about');
  String get legal => translate('legal');
  String get appLock => translate('app_lock');
  String get requirePinToUnlock => translate('require_pin_to_unlock');
  String get biometricAuthentication => translate('biometric_authentication');
  String get useFingerprintOrFaceId => translate('use_fingerprint_or_face_id');
  String get theme => translate('theme');
  String get system => translate('system');
  String get light => translate('light');
  String get dark => translate('dark');
  String get currency => translate('currency');
  String get clearCache => translate('clear_cache');
  String get clearCachedDataAndImages =>
      translate('clear_cached_data_and_images');
  String get exportData => translate('export_data');
  String get exportBusinessData => translate('export_business_data');
  String get appVersion => translate('app_version');
  String get privacyPolicy => translate('privacy_policy');
  String get termsOfService => translate('terms_of_service');
  String get logoutConfirmMessage => translate('logout_confirm_message');
  String get appLockEnabled => translate('app_lock_enabled');
  String get appLockDisabled => translate('app_lock_disabled');
  String get enterPinToDisableAppLock =>
      translate('enter_pin_to_disable_app_lock');
  String get biometricNotAvailable => translate('biometric_not_available');
  String get enableBiometricAuthentication =>
      translate('enable_biometric_authentication');
  String get setPin => translate('set_pin');
  String get confirmPin => translate('confirm_pin');
  String get pinsDoNotMatch => translate('pins_do_not_match');
  String get incorrectPin => translate('incorrect_pin');
  String get addBankAccountToPayByBank =>
      translate('add_bank_account_to_pay_by_bank');
  String get walkInCustomer => translate('walk_in_customer');
  String get updateAvailableTitle => translate('update_available_title');
  String get updateAvailableBody => translate('update_available_body');
  String get updateRequiredTitle => translate('update_required_title');
  String get updateRequiredBody => translate('update_required_body');
  String get updateLater => translate('update_later');
  String get updateDownloading => translate('update_downloading');
  String get updateFailed => translate('update_failed');
  String get updateInstallHint => translate('update_install_hint');
  String get webUpdateTitle => translate('web_update_title');
  String get webUpdateBody => translate('web_update_body');
  String get reload => translate('reload');
  String get iosInstallTitle => translate('ios_install_title');
  String get iosInstallBody => translate('ios_install_body');
  String get gotIt => translate('got_it');
  String get customerRequiredForCredit =>
      translate('customer_required_for_credit');
  String get pinLockedWait => translate('pin_locked_wait');
  String get notEnoughCash => translate('not_enough_cash');
  String get cashWillGoNegative => translate('cash_will_go_negative');
  String get recordAnyway => translate('record_anyway');
  String get netSales => translate('net_sales');
  String get editCustomer => translate('edit_customer');
  String get editSupplier => translate('edit_supplier');
  String get deleteSupplier => translate('delete_supplier');
  String get deleteContactConfirm => translate('delete_contact_confirm');
  String get settleBalanceBeforeDelete =>
      translate('settle_balance_before_delete');
  String get syncBeforeEdit => translate('sync_before_edit');
  String get archived => translate('archived');
  String get restore => translate('restore');
  String get showDeleted => translate('show_deleted');
  String get restored => translate('restored');
  String get noDeletedContacts => translate('no_deleted_contacts');
  String get syncingBeforeSignOut => translate('syncing_before_sign_out');
  String get unsyncedChangesWillBeLost =>
      translate('unsynced_changes_will_be_lost');
  String get signOutAnyway => translate('sign_out_anyway');
  String get stockValueAtCost => translate('stock_value_at_cost');
  String get atSalePrice => translate('at_sale_price');
  String get expectedMargin => translate('expected_margin');
  String get staffSalaries => translate('staff_salaries');
  String get cashSales => translate('cash_sales');
  String get creditSales => translate('credit_sales');
  String get discountsGiven => translate('discounts_given');
  String get taxCollectedNotIncome => translate('tax_collected_not_income');
  String get profitNeedsConnection => translate('profit_needs_connection');
  String get enterPin => translate('enter_pin');
  String get pinHint => translate('pin_hint');
  String get set => translate('set');
  String get verify => translate('verify');
  String get languageUpdated => translate('language_updated');
  String get themeUpdated => translate('theme_updated');
  String get currencyUpdated => translate('currency_updated');
  String get clearCacheMessage => translate('clear_cache_message');
  String get cacheClearedSuccessfully =>
      translate('cache_cleared_successfully');
  String get dataExportComingSoon => translate('data_export_coming_soon');
  String get clear => translate('clear');
  String get addStaff => translate('add_staff');
  String get role => translate('role');
  String get recordSalary => translate('record_salary');
  String get salaryRecordedSuccessfully =>
      translate('salary_recorded_successfully');
  String get selectStaff => translate('select_staff');
  String get staffMemberCreatedSuccessfully =>
      translate('staff_member_created_successfully');
  String get purchaseRecordedSuccessfully =>
      translate('purchase_recorded_successfully');
  String get recordPurchase => translate('record_purchase');
  String get recordPurchaseFor => translate('record_purchase_for');
  String get purchaseAmount => translate('purchase_amount');
  String get resolveSyncConflicts => translate('resolve_sync_conflicts');
  String get allConflictsResolvedSuccessfully =>
      translate('all_conflicts_resolved_successfully');
  String get thisField => translate('this_field');
  String get fieldIsRequired => translate('field_is_required');
  String get invalidPhoneNumberFormat =>
      translate('invalid_phone_number_format');
  String get phoneDigitsOnly => translate('phone_digits_only');
  String get otpRequired => translate('otp_required');
  String get otpMustBe6Digits => translate('otp_must_be_6_digits');
  String get otpDigitsOnly => translate('otp_digits_only');
  String get pinRequired => translate('pin_required');
  String get pinMustBe4Digits => translate('pin_must_be_4_digits');
  String get pinDigitsOnly => translate('pin_digits_only');
  String get emailRequired => translate('email_required');
  String get invalidEmailAddress => translate('invalid_email_address');
  String get amountRequired => translate('amount_required');
  String get invalidAmount => translate('invalid_amount');
  String get amountMustBeGreaterThanZero =>
      translate('amount_must_be_greater_than_zero');
  String get quantityRequired => translate('quantity_required');
  String get invalidQuantity => translate('invalid_quantity');
  String get quantityMustBeGreaterThanZero =>
      translate('quantity_must_be_greater_than_zero');
  String get fieldMustBeAtLeast => translate('field_must_be_at_least');
  String get fieldMustBeAtMost => translate('field_must_be_at_most');
  String get fieldCannotBeNegative => translate('field_cannot_be_negative');
  String get noBankAccounts => translate('no_bank_accounts');
  String get addFirstBankAccount => translate('add_first_bank_account');
  String get noDevices => translate('no_devices');
  String get unknownDevice => translate('unknown_device');
  String get signInToAddDevice => translate('sign_in_to_add_device');
  String get active => translate('active');
  String get inactive => translate('inactive');
  String get lastSync => translate('last_sync');
  String get noCategoriesAvailable => translate('no_categories_available');
  String get noExpenses => translate('no_expenses');
  String get startTrackingExpenses => translate('start_tracking_expenses');
  String get expense => translate('expense');
  String get itemsOptional => translate('items_optional');
  String get noItemsAddedForPurchase =>
      translate('no_items_added_for_purchase');
  String get failedToRecordPurchase => translate('failed_to_record_purchase');
  String get currentStock => translate('current_stock');
  String get from => translate('from');
  String get purchase => translate('purchase');
  String get paymentMade => translate('payment_made');
  String get noStaffMembers => translate('no_staff_members');
  String get addFirstStaffMember => translate('add_first_staff_member');
  String get staffName => translate('staff_name');
  String get nameHint => translate('name_hint');
  String get roleOptional => translate('role_optional');
  String get roleHint => translate('role_hint');
  String get phoneOptional => translate('phone_optional');
  String get email => translate('email');
  String get emailHint => translate('email_hint');
  String get addressHint => translate('address_hint');
  String get supplierNameHint => translate('supplier_name_hint');
  String get customerNameHint => translate('customer_name_hint');
  String get syncConflictsDetected => translate('sync_conflicts_detected');
  String get syncConflictsDescription =>
      translate('sync_conflicts_description');
  String get noConflictsToResolve => translate('no_conflicts_to_resolve');
  String get resolveAllConflicts => translate('resolve_all_conflicts');
  String get failedToResolveConflicts =>
      translate('failed_to_resolve_conflicts');
  String get idLabel => translate('id_label');
  String get serverVersion => translate('server_version');
  String get yourVersion => translate('your_version');
  String get updated => translate('updated');
  String get closingBalance => translate('closing_balance');
  String get totalInflow => translate('total_inflow');
  String get totalOutflow => translate('total_outflow');
  String get netCashFlow => translate('net_cash_flow');
  String get transactions => translate('transactions');
  String get noTransactionsFound => translate('no_transactions_found');
  String get totalExpenses => translate('total_expenses');
  String get byCategory => translate('by_category');
  String get uncategorized => translate('uncategorized');
  String get percentOfTotal => translate('percent_of_total');
  String get dailyBreakdown => translate('daily_breakdown');
  String get totalItems => translate('total_items');
  String get totalValue => translate('total_value');
  String get outOfStock => translate('out_of_stock');
  String get lowStockItemsTitle => translate('low_stock_items_title');
  String get allItems => translate('all_items');
  String get currentLabel => translate('current_label');
  String get minLabel => translate('min_label');
  String get stockLabel => translate('stock_label');
  String get totalRevenue => translate('total_revenue');
  String get netProfitLoss => translate('net_profit_loss');
  String get profitMarginLabel => translate('profit_margin_label');
  String get revenueBreakdown => translate('revenue_breakdown');
  String get expenseBreakdown => translate('expense_breakdown');
  String get averageOrderValue => translate('average_order_value');
  String get periodBreakdown => translate('period_breakdown');
  String get cashLabel => translate('cash_label');
  String get creditLabel => translate('credit_label');
  String get invoiceCount => translate('invoice_count');
  String get daily => translate('daily');
  String get weekly => translate('weekly');
  String get monthly => translate('monthly');
  String get weekOf => translate('week_of');
  String get reminderResolved => translate('reminder_resolved');
  String get failedToResolveReminder => translate('failed_to_resolve_reminder');
  String get noReminders => translate('no_reminders');
  String get allRemindersResolved => translate('all_reminders_resolved');
  String get unknown => translate('unknown');
  String get customerCredit => translate('customer_credit');
  String get supplierPayment => translate('supplier_payment');
  String get dueDate => translate('due_date');
  String get share => translate('share');
  String get whatsapp => translate('whatsapp');
  String get invoice => translate('invoice');
  String get invoiceNumber => translate('invoice_number');
  String get invoiceType => translate('invoice_type');
  String get credit => translate('credit');
  String get paid => translate('paid');
  String get refresh => translate('refresh');
  String get filter => translate('filter');
  String get resolved => translate('resolved');
  String get overdue => translate('overdue');
  String get markResolved => translate('mark_resolved');
  String get noCustomers => translate('no_customers');
  String get noInvoices => translate('no_invoices');
  String get enterMobileNumber => translate('enter_mobile_number');
  String get enterEmailAddress => translate('enter_email_address');
  String get pleaseWait => translate('please_wait');
  String get languageNotAvailable => translate('language_not_available');
  String get selectYourLanguage => translate('select_your_language');
  String get languagePolicyNotice => translate('language_policy_notice');
  String get verifying => translate('verifying');
  String get enterLoginPin => translate('enter_login_pin');
  String get forgotPin => translate('forgot_pin');
  String get forgotPinMessage => translate('forgot_pin_message');
  String get useBiometric => translate('use_biometric');
  String get setUpDigiKhata => translate('set_up_digi_khata');
  String get finish => translate('finish');
  String get next => translate('next');
  String get start => translate('start');
  String get ownerName => translate('owner_name');
  String get ownerNameHint => translate('owner_name_hint');
  String get businessNameHint => translate('business_name_hint');
  String get businessCategoryQuestion =>
      translate('business_category_question');
  String get enterBusinessCategory => translate('enter_business_category');
  String get selectBusinessCategory => translate('select_business_category');
  String get businessTypeQuestion => translate('business_type_question');
  String get enterBusinessType => translate('enter_business_type');
  String get businessAddress => translate('business_address');
  String get googleLocation => translate('google_location');
  String get locationNotAvailable => translate('location_not_available');
  String get addressLineHint => translate('address_line_hint');
  String get areaHint => translate('area_hint');
  String get cityHint => translate('city_hint');
  String get congratulations => translate('congratulations');
  String get businessReady => translate('business_ready');
  String get collection => translate('collection');
  String get addBank => translate('add_bank');
  String get addBanks => translate('add_banks');
  String get addEntriesMaintainKhata => translate('add_entries_maintain_khata');
  String get manageBankBalance => translate('manage_bank_balance');
  String get bill => translate('bill');
  String get addCustomers => translate('add_customers');
  String get sendPaymentReminders => translate('send_payment_reminders');
  String get addSuppliers => translate('add_suppliers');
  String get managePurchases => translate('manage_purchases');
  String get sale => translate('sale');
  String get digiPos => translate('digi_pos');
  String get money => translate('money');
  String get business => translate('business');
  String get createInvoice => translate('create_invoice');
  String get khata => translate('khata');
  String get language => translate('language');
  String get summary => translate('summary');
  String get stockGone => translate('stock_gone');
  String get stockLeft => translate('stock_left');
  String get sales => translate('sales');
  String get grossProfit => translate('gross_profit');
  String get salesRevenue => translate('sales_revenue');
  String get cogs => translate('cogs');
  String get grossMarginPercent => translate('gross_margin_percent');
  String get kpi => translate('kpi');
  String get value => translate('value');
  String get metric => translate('metric');
  String get invoiceWiseStockGone => translate('invoice_wise_stock_gone');
  String get customerWiseBreakdown => translate('customer_wise_breakdown');
  String get profitLossSummary => translate('profit_loss_summary');
  String get noInvoiceSalesInRange => translate('no_invoice_sales_in_range');
  String get noCustomerSalesInRange => translate('no_customer_sales_in_range');
  String periodLabel(String period, int days) => translate('period_label')
      .replaceFirst('{period}', period)
      .replaceFirst('{days}', '$days');
  String get remainingStockSnapshot => translate('remaining_stock_snapshot');
  String get leftQty => translate('left_qty');
  String get qtyLabel => translate('qty_label');
  String get unknownCustomer => translate('unknown_customer');
  String get thisWeek => translate('this_week');
  String get last3Months => translate('last_3_months');
  String get invoiceCreated => translate('invoice_created');
  String get invoiceUpdated => translate('invoice_updated');
  String get invoiceDeleted => translate('invoice_deleted');
  String get paymentUpdated => translate('payment_updated');
  String get paymentDeleted => translate('payment_deleted');
  String get reminderCreated => translate('reminder_created');
  String get backupShareSubject => translate('backup_share_subject');
  String get reportSharedSuccessfully =>
      translate('report_shared_successfully');
  String get reportReadyToShare => translate('report_ready_to_share');
  String get unableToShareReport => translate('unable_to_share_report');
  String get unableToGenerateReportPdf =>
      translate('unable_to_generate_report_pdf');
  String get unableToLoadPdfFriendly =>
      translate('unable_to_load_pdf_friendly');
  String pageXOfY(int current, int total) => translate('page_x_of_y')
      .replaceFirst('{current}', '$current')
      .replaceFirst('{total}', '$total');
  String get generatedBy => translate('generated_by');
  String get failedToSendOtp => translate('failed_to_send_otp');
  String get failedToVerifyOtp => translate('failed_to_verify_otp');
  String get failedToRefreshToken => translate('failed_to_refresh_token');
  String get failedToSetPin => translate('failed_to_set_pin');
  String get failedToVerifyPin => translate('failed_to_verify_pin');
  String get failedToCreateInvoice => translate('failed_to_create_invoice');
  String get failedToLoadInvoices => translate('failed_to_load_invoices');
  String get failedToDownloadPdf => translate('failed_to_download_pdf');
  String get unexpectedErrorOccurred => translate('unexpected_error_occurred');
  String get invalidPhoneNumber => translate('invalid_phone_number');
  String get invalidOtpCode => translate('invalid_otp_code');
  String get noInternetConnection => translate('no_internet_connection');
  String get teamAndRoles => translate('team_and_roles');
  String get roles => translate('roles');
  String get team => translate('team');
  String get teamUsers => translate('team_users');
  String get createRole => translate('create_role');
  String get addTeamUser => translate('add_team_user');
  String get changeRole => translate('change_role');
  String get roleName => translate('role_name');
  String get roleNameHint => translate('role_name_hint');
  String get roleNameRequired => translate('role_name_required');
  String get namePhoneRoleRequired => translate('name_phone_role_required');
  String get nameEmailRoleRequired => translate('name_email_role_required');
  String get selectRole => translate('select_role');
  String get noRolesCreatedYet => translate('no_roles_created_yet');
  String get noTeamUsersYet => translate('no_team_users_yet');
  String get createAtLeastOneRole => translate('create_at_least_one_role');
  String permissionsCount(int count) =>
      translate('permissions_count').replaceFirst('{count}', '$count');
  String roleWithValue(String role) =>
      translate('role_with_value').replaceFirst('{role}', role);
  String get roleCreated => translate('role_created');
  String get teamUserAdded => translate('team_user_added');
  String get teamUserUpdated => translate('team_user_updated');
  String get unableToCreateRole => translate('unable_to_create_role');
  String get unableToAddTeamUser => translate('unable_to_add_team_user');
  String get unableToUpdateTeamUser => translate('unable_to_update_team_user');
  String get unableToLoadTeamAccess => translate('unable_to_load_team_access');
  String get update => translate('update');
  String get status => translate('status');
  String get previousBalance => translate('previous_balance');
  String get newBalance => translate('new_balance');
  String get paymentHistory => translate('payment_history');
  String get receipt => translate('receipt');
  String get amountReceived => translate('amount_received');
  String get receivedNow => translate('received_now');
  String get paymentMethod => translate('payment_method');
  String get againstInvoice => translate('against_invoice');
  String get cashPayment => translate('cash_payment');
  String get bankTransfer => translate('bank_transfer');
  String get cheque => translate('cheque');
  String get statement => translate('statement');
  String get thisQuarter => translate('this_quarter');
  String get lastQuarter => translate('last_quarter');
  String get debit => translate('debit');
  String get creditColumn => translate('credit_column');
  String get periodWord => translate('period_word');
  String get allTime => translate('all_time');
  String get partiallyPaid => translate('partially_paid');
  String get amountInWords => translate('amount_in_words');
  String get thankYouForBusiness => translate('thank_you_for_business');
  String get balanceDue => translate('balance_due');
  String get topCustomers => translate('top_customers');
  String get topItems => translate('top_items');
  String get paymentModeSplit => translate('payment_mode_split');
  String get invoicesCount => translate('invoices_count');
  String get lastSale => translate('last_sale');
  String get rate => translate('rate');

  /// Returns the localized message for a known error key, or null if unknown.
  String? messageForKey(String? key) {
    if (key == null) return null;
    final value = _localizedValues[locale.languageCode]?[key];
    if (value == null || value == key) return null;
    return value;
  }
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return ['en', 'ur', 'ar'].contains(locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
