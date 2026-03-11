import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';

class EmailService {
  static final EmailService _instance = EmailService._internal();
  factory EmailService() => _instance;
  EmailService._internal();

  static const String _gmailEmail = 'imagivite@gmail.com';
  static const String _gmailAppPassword = 'jzpxenkocxhjyqsa';

  SmtpServer get smtpServer => gmail(_gmailEmail, _gmailAppPassword);

  // Test connection method
  Future<bool> testConnection() async {
    try {
      print('🔧 Testing SMTP connection...');
      print('📧 Using email: $_gmailEmail');

      final message = Message()
        ..from = Address(_gmailEmail, 'turf')
        ..recipients.add(_gmailEmail)
        ..subject = 'turf - SMTP Connection Test'
        ..text =
            'This is a test email to verify SMTP configuration is working correctly.';

      final sendReport = await send(message, smtpServer);
      print('✅ SMTP Connection Test: SUCCESS');
      return true;
    } catch (e) {
      print('❌ SMTP Connection Test: FAILED');
      print('💥 Error: $e');
      return false;
    }
  }

  // Enhanced Owner Credentials Email
  Future<void> sendOwnerCredentials({
    required String email,
    required String turfName,
    required String turfCode,
    required bool isNewAccount,
    required String temporaryPassword,
  }) async {
    print('📧 Sending owner credentials to: $email');

    final connectionOk = await testConnection();
    if (!connectionOk) {
      throw Exception(
          '❌ Email service not configured. Please check Gmail settings.');
    }

    final subject = isNewAccount
        ? 'Welcome to turf - Your Owner Account is Ready!'
        : 'turf - You\'ve Been Added as Owner!';

    final message = Message()
      ..from = Address(_gmailEmail, 'turf Team')
      ..recipients.add(email)
      ..subject = subject
      ..html = _buildOwnerEmailTemplate(
        email: email,
        turfName: turfName,
        turfCode: turfCode,
        isNewAccount: isNewAccount,
        temporaryPassword: temporaryPassword,
      );

    try {
      await send(message, smtpServer);
      print('✅ Owner credentials email sent to: $email');
    } catch (e) {
      print('❌ Error sending owner email: $e');
      rethrow;
    }
  }

  // Enhanced Manager Credentials Email
  Future<void> sendManagerCredentials({
    required String email,
    required String turfName,
    required String turfCode,
    required bool isNewAccount,
    required String temporaryPassword,
  }) async {
    print('📧 Sending manager credentials to: $email');

    final connectionOk = await testConnection();
    if (!connectionOk) {
      throw Exception(
          '❌ Email service not configured. Please check Gmail settings.');
    }

    final subject = isNewAccount
        ? 'Welcome to turf - Your Manager Account is Ready!'
        : 'turf - You\'ve Been Added as Manager!';

    final message = Message()
      ..from = Address(_gmailEmail, 'turf Team')
      ..recipients.add(email)
      ..subject = subject
      ..html = _buildManagerEmailTemplate(
        email: email,
        turfName: turfName,
        turfCode: turfCode,
        isNewAccount: isNewAccount,
        temporaryPassword: temporaryPassword,
      );

    try {
      await send(message, smtpServer);
      print('✅ Manager credentials email sent to: $email');
    } catch (e) {
      print('❌ Error sending manager email: $e');
      rethrow;
    }
  }

  // SIMPLIFIED: Main method - try create, catch if exists
  Future<void> createUserAndSendEmail({
    required String email,
    required String userType,
    required String turfName,
    required String turfCode,
  }) async {
    try {
      print('👤 Processing $userType account for: $email');

      String temporaryPassword = '';
      bool isNewAccount = false;

      // ALWAYS generate a password first
      temporaryPassword = _generateSecurePassword();
      print('🔐 Generated password: $temporaryPassword');

      // Try to create the user - this is the cleanest approach
      try {
        print('🆕 Attempting to create new user account...');
        isNewAccount = true;

        await _createNewUser(
          email: email,
          password: temporaryPassword,
          userType: userType,
          turfName: turfName,
          turfCode: turfCode,
        );

        print('✅ New user account created successfully');
      } on FirebaseAuthException catch (authError) {
        if (authError.code == 'email-already-in-use') {
          // User already exists - update their role instead
          print('ℹ️ User already exists, updating role in Firestore...');
          isNewAccount = false;
          temporaryPassword = 'YOUR_EXISTING_PASSWORD'; // Placeholder for email

          await _updateExistingUserRole(
            email: email,
            userType: userType,
            turfName: turfName,
            turfCode: turfCode,
          );
        } else {
          // Some other Firebase Auth error
          print(
              '❌ Firebase Auth error: ${authError.code} - ${authError.message}');
          rethrow;
        }
      }

      // Send appropriate email based on user type and account status
      if (userType == 'Owner') {
        await sendOwnerCredentials(
          email: email,
          turfName: turfName,
          turfCode: turfCode,
          isNewAccount: isNewAccount,
          temporaryPassword: temporaryPassword,
        );
      } else {
        await sendManagerCredentials(
          email: email,
          turfName: turfName,
          turfCode: turfCode,
          isNewAccount: isNewAccount,
          temporaryPassword: temporaryPassword,
        );
      }

      print('🎉 $userType account setup completed for: $email');
    } catch (e) {
      print('❌ Error creating/updating user: $e');
      rethrow;
    }
  }

  // Create new user in Firebase
  Future<void> _createNewUser({
    required String email,
    required String password,
    required String userType,
    required String turfName,
    required String turfCode,
  }) async {
    print('📝 Creating Firebase Auth user with email: $email');
    print('🔐 Using password: $password'); // DEBUG - remove in production

    // Create user in Firebase Auth
    UserCredential userCredential =
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    print('✅ Firebase Auth user created with UID: ${userCredential.user!.uid}');

    // Update user profile
    await userCredential.user!.updateDisplayName('$userType - $turfName');
    print('✅ Display name updated');

    // Send email verification
    try {
      await userCredential.user!.sendEmailVerification();
      print('✅ Email verification sent');
    } catch (e) {
      print('⚠️ Could not send verification email: $e');
      // Don't throw - continue with account creation
    }

    // Store user data in Firestore
    await _storeUserInFirestore(
      uid: userCredential.user!.uid,
      email: email,
      userType: userType,
      turfName: turfName,
      turfCode: turfCode,
      isNewAccount: true,
    );
  }

  // Update existing user role in Firestore
  Future<void> _updateExistingUserRole({
    required String email,
    required String userType,
    required String turfName,
    required String turfCode,
  }) async {
    try {
      // Try to find user in Firestore by email
      final querySnapshot = await FirebaseFirestore.instance
          .collection('Users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        // User exists in Firestore - update their role
        final userDoc = querySnapshot.docs.first;
        final uid = userDoc.id;

        print('✅ Found user in Firestore with UID: $uid');

        await _updateUserInFirestore(
          uid: uid,
          email: email,
          userType: userType,
          turfName: turfName,
          turfCode: turfCode,
        );
        print('✅ Existing user role updated in Firestore');
      } else {
        // User exists in Auth but not in Firestore
        // This shouldn't happen in normal flow, but we'll handle it
        print('⚠️ User exists in Auth but not in Firestore');
        print('⚠️ Creating Firestore record...');

        // Use a temporary UID - user will need to login to complete linking
        final tempUid = 'temp_${email.hashCode.abs()}';

        await _storeUserInFirestore(
          uid: tempUid,
          email: email,
          userType: userType,
          turfName: turfName,
          turfCode: turfCode,
          isNewAccount: false,
        );

        print('✅ Created Firestore record with temp UID');
        print('ℹ️ User must login to complete account linking');
      }
    } catch (e) {
      print('❌ Error updating existing user role: $e');
      rethrow;
    }
  }

  // Store user data in Firestore
  Future<void> _storeUserInFirestore({
    required String uid,
    required String email,
    required String userType,
    required String turfName,
    required String turfCode,
    required bool isNewAccount,
  }) async {
    try {
      Map<String, dynamic> userData = {
        'uid': uid,
        'email': email,
        'user_type': userType,
        'display_name': '$userType - $turfName',
        'turf_name': turfName,
        'turf_code': turfCode,
        'updated_at': FieldValue.serverTimestamp(),
        'is_verified': !isNewAccount,
      };

      // Add timestamp based on account type
      if (isNewAccount) {
        userData['created_at'] = FieldValue.serverTimestamp();
      } else {
        userData['role_updated_at'] = FieldValue.serverTimestamp();
      }

      // Add role-specific fields using arrayUnion to preserve existing data
      if (userType == 'Owner') {
        userData['owner_turfs'] = FieldValue.arrayUnion([turfName]);
        userData['owner_turf_codes'] = FieldValue.arrayUnion([turfCode]);
      } else if (userType == 'Manager') {
        userData['managed_turfs'] = FieldValue.arrayUnion([turfName]);
        userData['managed_turf_codes'] = FieldValue.arrayUnion([turfCode]);
      }

      await FirebaseFirestore.instance.collection('Users').doc(uid).set(
            userData,
            SetOptions(merge: true),
          );

      print('✅ User data stored/updated in Firestore');
    } catch (e) {
      print('❌ Error storing user data: $e');
      rethrow;
    }
  }

  // Update existing user in Firestore
  Future<void> _updateUserInFirestore({
    required String uid,
    required String email,
    required String userType,
    required String turfName,
    required String turfCode,
  }) async {
    try {
      Map<String, dynamic> updateData = {
        'user_type': userType,
        'updated_at': FieldValue.serverTimestamp(),
        'role_updated_at': FieldValue.serverTimestamp(),
      };

      // Add role-specific fields using arrayUnion
      if (userType == 'Owner') {
        updateData['owner_turfs'] = FieldValue.arrayUnion([turfName]);
        updateData['owner_turf_codes'] = FieldValue.arrayUnion([turfCode]);
        // Remove from manager arrays if they were previously a manager
        updateData['managed_turfs'] = FieldValue.arrayRemove([turfName]);
        updateData['managed_turf_codes'] = FieldValue.arrayRemove([turfCode]);
      } else if (userType == 'Manager') {
        updateData['managed_turfs'] = FieldValue.arrayUnion([turfName]);
        updateData['managed_turf_codes'] = FieldValue.arrayUnion([turfCode]);
        // Remove from owner arrays if they were previously an owner
        updateData['owner_turfs'] = FieldValue.arrayRemove([turfName]);
        updateData['owner_turf_codes'] = FieldValue.arrayRemove([turfCode]);
      }

      await FirebaseFirestore.instance
          .collection('Users')
          .doc(uid)
          .update(updateData);

      print('✅ User data updated in Firestore');
    } catch (e) {
      print('❌ Error updating user data: $e');
      rethrow;
    }
  }

  // Enhanced password generator - SECURE VERSION
  String _generateSecurePassword({int length = 12}) {
    const upperCase = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    const lowerCase = 'abcdefghijklmnopqrstuvwxyz';
    const numbers = '0123456789';
    const symbols = '!@#\$%^&*';

    String allChars = upperCase + lowerCase + numbers + symbols;
    final random = Random.secure();

    // Ensure password contains at least one of each type
    String password = upperCase[random.nextInt(upperCase.length)] +
        lowerCase[random.nextInt(lowerCase.length)] +
        numbers[random.nextInt(numbers.length)] +
        symbols[random.nextInt(symbols.length)];

    // Fill the rest with random characters
    for (int i = password.length; i < length; i++) {
      password += allChars[random.nextInt(allChars.length)];
    }

    // Shuffle the password
    List<String> passwordList = password.split('');
    passwordList.shuffle(random);
    return passwordList.join();
  }

  // Email templates (keeping them complete)
  String _buildOwnerEmailTemplate({
    required String email,
    required String turfName,
    required String turfCode,
    required bool isNewAccount,
    required String temporaryPassword,
  }) {
    if (isNewAccount) {
      return '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>turf Owner Account</title>
</head>
<body style="font-family: 'Segoe UI', Arial, sans-serif; margin: 0; padding: 0; background: #f5f5f5;">
  <div style="max-width: 600px; margin: 0 auto; background: white; border-radius: 12px; overflow: hidden; box-shadow: 0 4px 6px rgba(0,0,0,0.1);">
    <div style="background: linear-gradient(135deg, #8B5FBF 0%, #6A3093 100%); padding: 30px; text-align: center; color: white;">
      <h1 style="margin: 0; font-size: 28px; font-weight: 600;">turf</h1>
      <p style="margin: 10px 0 0; opacity: 0.9; font-size: 16px;">Turf Booking Platform</p>
    </div>
    
    <div style="padding: 40px 30px;">
      <h2 style="color: #333; margin-top: 0; font-size: 24px;">🎉 Welcome to turf!</h2>
      
      <p style="color: #666; line-height: 1.6; font-size: 16px;">
        Your owner account has been successfully created and you now have access to manage your turf on turf.
      </p>
      
      <div style="background: #f8f9fa; padding: 20px; border-radius: 10px; margin: 25px 0; border: 1px solid #e9ecef;">
        <h3 style="color: #495057; margin-top: 0; font-size: 18px;">🏟️ Turf Information</h3>
        <table style="width: 100%; border-collapse: collapse;">
          <tr>
            <td style="padding: 8px 0; color: #6c757d; width: 120px;"><strong>Turf Name:</strong></td>
            <td style="padding: 8px 0; color: #495057;">$turfName</td>
          </tr>
          <tr>
            <td style="padding: 8px 0; color: #6c757d;"><strong>Turf Code:</strong></td>
            <td style="padding: 8px 0; color: #495057;"><code style="background: #e9ecef; padding: 4px 8px; border-radius: 4px;">$turfCode</code></td>
          </tr>
          <tr>
            <td style="padding: 8px 0; color: #6c757d;"><strong>Role:</strong></td>
            <td style="padding: 8px 0; color: #495057;">🏆 Turf Owner</td>
          </tr>
        </table>
      </div>
      
      <div style="background: #e8f5e8; padding: 15px; border-radius: 8px; margin: 15px 0; border-left: 4px solid #4CAF50;">
        <h3 style="margin-top: 0; color: #2e7d32;">🔐 Your Login Credentials</h3>
        <p><strong>Email:</strong> $email</p>
        <p><strong>Temporary Password:</strong> 
          <code style="background: #fff; padding: 8px 12px; border-radius: 4px; font-weight: bold; font-size: 18px; display: inline-block; margin: 8px 0; letter-spacing: 1px; user-select: all;">$temporaryPassword</code>
        </p>
        <p style="color: #d32f2f; font-size: 14px; margin-top: 15px;">
          <strong>⚠️ IMPORTANT Security Notice:</strong><br>
          • Copy this password carefully - it's case sensitive<br>
          • Change your password immediately after first login<br>
          • Do not share this password with anyone
        </p>
      </div>
      
      <div style="background: #e3f2fd; padding: 20px; border-radius: 8px; margin: 20px 0; border-left: 4px solid #2196F3;">
        <h3 style="margin-top: 0; color: #1565c0;">🚀 Getting Started</h3>
        <ol style="color: #424242; padding-left: 20px; line-height: 1.8;">
          <li><strong>Download the turf Owner App</strong> from your app store</li>
          <li><strong>Login</strong> using your email: <code style="background: #e3f2fd; padding: 2px 6px;">$email</code></li>
          <li><strong>Use the temporary password above</strong> to sign in</li>
          <li><strong>Change your password</strong> immediately in Settings for security</li>
          <li><strong>Verify your email address</strong> to access all features</li>
          <li><strong>Start managing</strong> your turf bookings and operations</li>
        </ol>
      </div>
    </div>
  </div>
</body>
</html>
      ''';
    } else {
      return '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>turf - Owner Role Added</title>
</head>
<body style="font-family: 'Segoe UI', Arial, sans-serif; margin: 0; padding: 0; background: #f5f5f5;">
  <div style="max-width: 600px; margin: 0 auto; background: white; border-radius: 12px; overflow: hidden; box-shadow: 0 4px 6px rgba(0,0,0,0.1);">
    <div style="background: linear-gradient(135deg, #8B5FBF 0%, #6A3093 100%); padding: 30px; text-align: center; color: white;">
      <h1 style="margin: 0; font-size: 28px; font-weight: 600;">turf</h1>
      <p style="margin: 10px 0 0; opacity: 0.9; font-size: 16px;">Turf Booking Platform</p>
    </div>
    
    <div style="padding: 40px 30px;">
      <h2 style="color: #333; margin-top: 0; font-size: 24px;">🏆 You've Been Added as Owner!</h2>
      
      <p style="color: #666; line-height: 1.6; font-size: 16px;">
        Your existing turf account has been granted Owner access to manage a new turf.
      </p>
      
      <div style="background: #f8f9fa; padding: 20px; border-radius: 10px; margin: 25px 0; border: 1px solid #e9ecef;">
        <h3 style="color: #495057; margin-top: 0; font-size: 18px;">🏟️ New Turf Information</h3>
        <table style="width: 100%; border-collapse: collapse;">
          <tr>
            <td style="padding: 8px 0; color: #6c757d; width: 120px;"><strong>Turf Name:</strong></td>
            <td style="padding: 8px 0; color: #495057;">$turfName</td>
          </tr>
          <tr>
            <td style="padding: 8px 0; color: #6c757d;"><strong>Turf Code:</strong></td>
            <td style="padding: 8px 0; color: #495057;"><code style="background: #e9ecef; padding: 4px 8px; border-radius: 4px;">$turfCode</code></td>
          </tr>
          <tr>
            <td style="padding: 8px 0; color: #6c757d;"><strong>Role:</strong></td>
            <td style="padding: 8px 0; color: #495057;">🏆 Turf Owner</td>
          </tr>
        </table>
      </div>
      
      <div style="background: #e3f2fd; padding: 20px; border-radius: 8px; margin: 20px 0; border-left: 4px solid #2196F3;">
        <h3 style="margin-top: 0; color: #1565c0;">🔐 Login Information</h3>
        <p><strong>Email:</strong> $email</p>
        <p><strong>Password:</strong> Your existing turf password</p>
        <p style="color: #666; font-size: 14px; margin-top: 10px;">
          💡 <strong>Note:</strong> Continue using your current password. No password changes were made.
        </p>
      </div>
      
      <div style="background: #e8f5e8; padding: 20px; border-radius: 8px; margin: 20px 0; border-left: 4px solid #4CAF50;">
        <h3 style="margin-top: 0; color: #2e7d32;">🚀 Access Your New Turf</h3>
        <ol style="color: #424242; padding-left: 20px; line-height: 1.8;">
          <li><strong>Open the turf Owner App</strong></li>
          <li><strong>Login</strong> with your existing credentials</li>
          <li><strong>Navigate to "My Turfs"</strong> section</li>
          <li><strong>Start managing</strong> your new turf operations</li>
        </ol>
      </div>
    </div>
  </div>
</body>
</html>
      ''';
    }
  }

  String _buildManagerEmailTemplate({
    required String email,
    required String turfName,
    required String turfCode,
    required bool isNewAccount,
    required String temporaryPassword,
  }) {
    // Similar structure - implement as needed
    return _buildOwnerEmailTemplate(
      email: email,
      turfName: turfName,
      turfCode: turfCode,
      isNewAccount: isNewAccount,
      temporaryPassword: temporaryPassword,
    ).replaceAll('Owner', 'Manager').replaceAll('🏆', '👔');
  }
}
