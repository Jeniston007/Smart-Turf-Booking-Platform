const { onDocumentCreated, onDocumentDeleted } = require("firebase-functions/v2/firestore");
const { onDocumentUpdated } = require("firebase-functions/v2/firestore");
const functions = require("firebase-functions");
const { onSchedule } = require("firebase-functions/v2/scheduler");
const crypto = require("crypto");
const fetch = require("node-fetch");
const admin = require("firebase-admin");
const axios = require("axios");
const cors = require("cors")({ origin: true });
const { getAuth } = require("firebase-admin/auth");
require("dotenv").config();


/**---------------------------Cashfree Credentials------------------- */
// Payment Gateway Credentials (for payments, orders, refunds)
const PG_CLIENT_ID = process.env.PG_CLIENT_ID;
const PG_CLIENT_SECRET = process.env.PG_CLIENT_SECRET;

// Payout Credentials (for beneficiary management, transfers)
const PAYOUT_CLIENT_ID = process.env.PAYOUT_CLIENT_ID;
const PAYOUT_CLIENT_SECRET = process.env.PAYOUT_CLIENT_SECRET;
const PAYOUT_PUBLIC_KEY_PEM = `-----BEGIN PUBLIC KEY-----
MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAtvQ3pIUc2wXfoZFANTCz
Z1sTEOPkr9u8h2/zmx36i2GLsprEqXJ8EbrPDsBy9etA4ajJl9QRjQB+eG+K5QZQ
+wyZ+jFMJ04/uvP1CcVBb/MVmrINh4jfeDyCx7KO3WavzSHTfPrq74mks1oOglKw
ScEx8gNQRTFJ838UioacEG68J4MS8WcMkQShW/MX8czr+xauHaTto/yWB4YH3wSH
HRLYCt9Ldb3v1knM8MaXxOGLa3M4T5VBIoC5O6SO7tTYwDZQ8eP/awfsrm4H05vS
TRixSsNuP2KiV1HdSK1SXu9ffDTQoMqkzj0F4nFOIJkeYuq8UChpHbszQcD/EX6A
jwIDAQAB
-----END PUBLIC KEY-----`;

// Other API Keys
const BREVO_API_KEY = process.env.BREVO_API_KEY;
const QIKCHAT_API_KEY = process.env.QIKCHAT_API_KEY;
const QIKBERRY_API_KEY = process.env.QIKBERRY_API_KEY;
const SENDER_ID = process.env.SENDER_ID;

// WhatsApp Templates
const TEMPLATE_ID_BOOKING = process.env.TEMPLATE_ID_BOOKING;
const TEMPLATE_ID_1 = process.env.TEMPLATE_ID_1;
const LANGUAGE = process.env.TEMPLATE_LANGUAGE;
const IMAGE_URL = process.env.IMAGE_URL;

admin.initializeApp();
const db = admin.firestore();
const messaging = admin.messaging();



//Funtion 1: Create User on Authentication
exports.createUserInAuth = onDocumentCreated("Users/{userId}", async (event) => {
  const user = event.data.data();
  const email = user.email;

  try {
    const newUser = await admin.auth().createUser({
      email: email,
      password: email,
    });
    console.log("User created:", newUser.uid);
  } catch (error) {
    console.error("Error creating user:", error);
  }
});


/**---------------------------Whatsapp messages Triggering Funtions------------------- */

exports.sendBookingConfirmationWtps =  onDocumentCreated("Bookings-History/{bookingId}", async (event) => {
  const data = event.data.data();
  if (!data?.user_id || !data?.payment_id) return;

  try {
    const userSnapshot = await db.collection("Users")
      .where("email", "==", data.user_id).get();
    if (userSnapshot.empty) return;

    const userData = userSnapshot.docs[0].data();
    const contactNumber = userData.contact_number;

    const response = await axios.post(
      "https://api.qikchat.in/v1/messages",
      {
        to_contact: contactNumber,
        type: "template",
        template: {
          name: TEMPLATE_ID_BOOKING, // Exact template name
          language: "en",
          components: [{
            type: "body",
            parameters: [
              { type: "text", text: userData.name || "Customer" }, // First placeholder
              { type: "text", text: data.payment_id || "refer registered email" } // Second placeholder
            ]
          }]
        }
      },
      { headers: { "QIKCHAT-API-KEY": QIKCHAT_API_KEY } }
    );

    console.log("✅ WhatsApp sent:", response.data);
  } catch (error) {
    console.error("❌ QikChat error:", error.response?.data || error.message);
  }
});


exports.sendWelcomeMessage = onDocumentCreated("Users/{userId}", async (event) => {
  const data = event.data.data(); // Get the new user data

  if (!data || !data.contact_number || !data.name) {
    console.error("❌ Invalid user data. Ensure 'phoneNumber' and 'name' fields are present.");
    return;
  }

  try {
    // Send WhatsApp message using QikChat API
    const { data: responseData } = await axios.post(
      "https://api.qikchat.in/v1/messages",
      {
        to_contact: data.contact_number, // User's phone number
        type: "template",
        template: {
          name: TEMPLATE_ID_1, // Use the template ID from QikChat
          language: LANGUAGE,
          components: [
            {
              type: "header", // Add image to header
              parameters: [
                {
                  type: "image",
                  image: { link: IMAGE_URL } // Provide a valid image URL
                }
              ]
            },
            {
              type: "body",
              parameters: [{ type: "text", text: data.name }] // Replace with user's name
            }
          ]
        }
      },
      {
        headers: { "QIKCHAT-API-KEY": QIKCHAT_API_KEY },
      }
    );

    console.log(`✅ WhatsApp welcome message sent to ${data.phoneNumber}:`, responseData);
  } catch (error) {
    console.error("❌ Error sending WhatsApp message:", error.response?.data || error);
  }
});



//Function 4: unselect the hold slot after 5 minutes
exports.autoReleaseSlot = onDocumentUpdated("Turfs/{turfId}/Slots/{slotId}", async (event) => {
  const newData = event.data.after.data();
  const previousData = event.data.before.data();
  const turfId = event.params.turfId;
  const slotId = event.params.slotId;

  const categories = ["Morning", "Noon", "Evening", "Twilight"];
  const updatePromises = [];

  for (const category of categories) {
    if (!newData[category]) continue;

    newData[category].forEach((slot, index) => {
      if (
        slot.ishold === true &&
        slot.ishold_by &&
        (previousData[category]?.[index]?.ishold !== true)
      ) {
        setTimeout(async () => {
          const slotDoc = await admin
            .firestore()
            .collection("Turfs")
            .doc(turfId)
            .collection("Slots")
            .doc(slotId)
            .get();

          if (!slotDoc.exists) return;
          const latestData = slotDoc.data();

          if (latestData[category][index].ishold === true) {
            latestData[category][index].ishold = false;
            latestData[category][index].ishold_by = "";

            updatePromises.push(
              admin
                .firestore()
                .collection("Turfs")
                .doc(turfId)
                .collection("Slots")
                .doc(slotId)
                .update({ [category]: latestData[category] })
            );
          }
        }, 300000);
      }
    });
  }

  return Promise.all(updatePromises);
});


/**---------------------------SMS Messeging Integrations------------------- */

exports.sendBookingConfirmationSMS = onDocumentCreated("Bookings-History/{bookingId}", async (event) => {
  const bookingData = event.data.data();
  if (!bookingData?.user_id) return;

  try {
    const userSnapshot = await admin.firestore().collection('Users')
      .where('email', '==', bookingData.user_id).limit(1).get();
    if (userSnapshot.empty) return;

    const userData = userSnapshot.docs[0].data();
    const contactNumber = userData.contact_number;
    if (!contactNumber) return;

    const response = await axios.post(
      "https://rest.qikberry.ai/v1/sms/messages",
      {
        to: `91${contactNumber}`,
        sender: SENDER_ID,
        service: "T",
        template: "Booking", // Template ID
        message: `Dear ${userData.name} turf : Great News ! Your Booking is confirmed! Your booking id is ${bookingData.payment_id} ! Thank you for choosing us !!! - imagivite`, // Fallback
        parameters: [userData.name, bookingData.payment_id] // For [11] and [12]
      },
      { headers: { Authorization: `Bearer ${QIKBERRY_API_KEY}` } }
    );
    console.log("✅ SMS sent:", response.data);
  } catch (error) {
    console.error("❌ Qikberry API error:", error.response?.data || error.message);
  }
});


/**---------------------------Payment gateway Integrations------------------- */




//function 5: Payment gateway integration - FIXED VERSION
exports.createOrderToken = functions.https.onRequest(async (req, res) => {
  // Enable CORS
  res.set('Access-Control-Allow-Origin', '*');
  res.set('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
  res.set('Access-Control-Allow-Headers', 'Content-Type, Authorization');

  // Handle preflight requests
  if (req.method === 'OPTIONS') {
    return res.status(200).send();
  }

  // Only allow POST requests
  if (req.method !== 'POST') {
    return res.status(405).json({ error: 'Method not allowed' });
  }

  try {
    const { amount, customer_id, customer_email, customer_phone } = req.body;

    console.log("🔄 Creating Cashfree order with data:", {
      amount,
      customer_id,
      customer_email,
      customer_phone
    });

    // Validate required fields
    if (!amount || !customer_id || !customer_email || !customer_phone) {
      console.error("❌ Missing required fields");
      return res.status(400).json({ 
        error: "Missing required fields: amount, customer_id, customer_email, customer_phone" 
      });
    }

    // Validate amount
    if (amount <= 0) {
      console.error("❌ Invalid amount:", amount);
      return res.status(400).json({ error: "Invalid amount" });
    }

    const headers = {
      "Content-Type": "application/json",
      "x-client-id": PG_CLIENT_ID,
      "x-client-secret": PG_CLIENT_SECRET,
      "x-api-version": "2022-09-01",
    };

    const payload = {
      order_amount: Number(amount),
      order_currency: "INR",
      customer_details: {
        customer_id: customer_id.toString(),
        customer_email: customer_email.toString(),
        customer_phone: customer_phone.toString().replace(/\D/g, ''), // Clean phone number
      },
      order_meta: {
        return_url: "https://turf.com/payment-return?order_id={order_id}"
      }
    };

    console.log("📤 Sending request to Cashfree:", {
      url: "https://api.cashfree.com/pg/orders",
      payload: payload
    });

    const response = await axios.post(
      "https://api.cashfree.com/pg/orders",
      payload,
      { 
        headers,
        timeout: 30000 // 30 second timeout
      }
    );

    console.log("✅ Cashfree API Response:", response.data);

    if (response.data && response.data.order_id) {
      return res.status(200).json({
        order_id: response.data.order_id,
        payment_session_id: response.data.payment_session_id
      });
    } else {
      console.error("❌ Invalid response from Cashfree:", response.data);
      return res.status(500).json({ error: "Invalid response from payment gateway" });
    }

  } catch (error) {
    console.error("❌ Error creating Cashfree order:", {
      message: error.message,
      response: error.response?.data,
      status: error.response?.status,
      headers: error.response?.headers
    });

    // More specific error handling
    if (error.response) {
      const status = error.response.status;
      const data = error.response.data;

      if (status === 401) {
        return res.status(401).json({ 
          error: "Payment gateway authentication failed. Please check your API credentials.",
          details: data
        });
      } else if (status === 400) {
        return res.status(400).json({ 
          error: "Invalid request to payment gateway",
          details: data
        });
      } else if (status === 500) {
        return res.status(500).json({ 
          error: "Payment gateway server error",
          details: data
        });
      } else {
        return res.status(status).json({ 
          error: "Payment gateway error",
          details: data
        });
      }
    } else if (error.request) {
      return res.status(503).json({ 
        error: "Network error: Unable to reach payment gateway"
      });
    } else {
      return res.status(500).json({ 
        error: "Internal server error: " + error.message
      });
    }
  }
});

exports.diagnosePayoutCredentials = functions.https.onRequest(async (req, res) => {
  res.set('Access-Control-Allow-Origin', '*');
  
  const diagnosis = {
    paymentGateway: {
      clientId: PG_CLIENT_ID,
      type: "PAYMENT_GATEWAY",
      environment: "PRODUCTION"
    },
    payout: {
      clientId: PAYOUT_CLIENT_ID,
      type: "PAYOUT",
      environment: "PRODUCTION"
    }
  };

  // Test payout credentials
  try {
    const response = await axios.post(
      "https://payout-api.cashfree.com/payout/v1/authorize",
      {},
      {
        headers: {
          "Content-Type": "application/json",
          "X-Client-Id": PAYOUT_CLIENT_ID,
          "X-Client-Secret": PAYOUT_CLIENT_SECRET,
        },
        timeout: 10000,
      }
    );
    
    diagnosis.payoutAuthTest = "SUCCESS";
    diagnosis.payoutResponse = response.data;
  } catch (error) {
    diagnosis.payoutAuthTest = "FAILED";
    diagnosis.payoutError = error.response?.data || error.message;
  }

  return res.status(200).json(diagnosis);
});

// Add this to verify your Cashfree credentials
exports.verifyCashfreeCredentials = functions.https.onRequest(async (req, res) => {
  res.set('Access-Control-Allow-Origin', '*');
  
  const credentials = {
    clientId: PG_CLIENT_ID,
    clientSecret: PG_CLIENT_SECRET,
    environment: "PRODUCTION"
  };

  // Basic validation
  const isValidClientId = credentials.clientId.startsWith('TEST') || credentials.clientId.startsWith('PROD');
  const isValidClientSecret = credentials.clientSecret.startsWith('cfsk_');
  
  return res.status(200).json({
    credentials: {
      clientId: credentials.clientId,
      clientIdValid: isValidClientId,
      clientSecretValid: isValidClientSecret,
      environment: credentials.environment,
      maskedSecret: credentials.clientSecret.substring(0, 10) + '...'
    },
    suggestions: !isValidClientId ? ["Check if you're using correct TEST/PROD credentials"] : [],
    apiEndpoint: "https://api.cashfree.com/pg/orders"
  });
});


//Refund Handling
const CASHFREE_CLIENT_ID = PG_CLIENT_ID;
const CASHFREE_CLIENT_SECRET = PG_CLIENT_SECRET;

exports.initiateRefund = functions.https.onRequest(async (req, res) => {
  // Set CORS headers
  res.set('Access-Control-Allow-Origin', '*');
  res.set('Access-Control-Allow-Methods', 'POST');
  res.set('Access-Control-Allow-Headers', 'Content-Type, Authorization');

  // Handle preflight request
  if (req.method === 'OPTIONS') {
    res.status(204).send('');
    return;
  }

  // Only allow POST requests
  if (req.method !== 'POST') {
    res.status(405).json({
      error: {
        code: 'method-not-allowed',
        message: 'Only POST requests are allowed'
      }
    });
    return;
  }

  // Validate authentication
  const authHeader = req.headers.authorization;
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    res.status(401).json({
      error: {
        code: 'unauthenticated',
        message: 'Authentication required'
      }
    });
    return;
  }

  // Process request
  try {
    const { orderId, refundAmount, refundId, refundNote } = req.body;

    if (!orderId || !refundAmount) {
      res.status(400).json({
        error: {
          code: 'invalid-argument',
          message: 'Missing required fields (orderId, refundAmount)'
        }
      });
      return;
    }

    const response = await axios.post(
      `https://api.cashfree.com/pg/orders/${orderId}/refunds`,
      {
        refund_id: refundId || `REFUND_${Date.now()}`,
        refund_amount: refundAmount,
        refund_note: refundNote || "Refund requested by user",
        refund_mode: "STANDARD"
      },
      {
        headers: {
          'Content-Type': 'application/json',
          'x-api-version': '2025-01-01',
          'x-client-id': CASHFREE_CLIENT_ID,
          'x-client-secret': CASHFREE_CLIENT_SECRET
        }
      }
    );

    res.status(200).json({
      success: true,
      data: response.data
    });

  } catch (error) {
    console.error('Refund Error:', error);
    const statusCode = error.response?.status || 500;
    res.status(statusCode).json({
      error: {
        code: 'internal',
        message: error.response?.data?.message || 'Failed to process refund',
        details: error.response?.data
      }
    });
  }
});


exports.getRefundStatus = functions.https.onRequest(async (req, res) => {
  // Set CORS headers
  res.set('Access-Control-Allow-Origin', '*');
  res.set('Access-Control-Allow-Methods', 'GET');
  res.set('Access-Control-Allow-Headers', 'Content-Type, Authorization');

  if (req.method === 'OPTIONS') {
    res.status(204).send('');
    return;
  }

  if (req.method !== 'GET') {
    return res.status(405).json({
      error: {
        code: 'method-not-allowed',
        message: 'Only GET requests are allowed'
      }
    });
  }

  try {
    const orderId = req.query.orderId;
    const refundId = req.query.refundId;

    if (!orderId || !refundId) {
      return res.status(400).json({
        error: {
          code: 'invalid-argument',
          message: 'Missing required query parameters: orderId, refundId'
        }
      });
    }

    const response = await axios.get(
      `https://api.cashfree.com/pg/orders/${orderId}/refunds/${refundId}`,
      {
        headers: {
          'x-api-version': '2025-01-01',
          'x-client-id': CASHFREE_CLIENT_ID,
          'x-client-secret': CASHFREE_CLIENT_SECRET
        }
      }
    );

    return res.status(200).json({
      success: true,
      data: response.data
    });

  } catch (error) {
    console.error('Get Refund Status Error:', error);
    const statusCode = error.response?.status || 500;
    return res.status(statusCode).json({
      error: {
        code: 'internal',
        message: error.response?.data?.message || 'Failed to fetch refund status',
        details: error.response?.data
      }
    });
  }
});
/**---------------------------Payout Handling------------------- */





// exports.addbenetest = functions.firestore
//   .onDocumentCreated("TestAddBene/{docId}", async (event) => {
//     console.log("🚀 Triggered addbenetest for new doc in TestAddBene");

//     try {
//       // 🔹 Hardcoded dummy data (replace later)
//       const data = {
//         beneficiary_id: "JOHN18011343",
//         beneficiary_name: "John Doe",
//         beneficiary_instrument_details: {
//           bank_account_number: "1223334444",
//           bank_ifsc: "HDFC0000001",
//           vpa: "test@upi"
//         },
//         beneficiary_contact_details: {
//           beneficiary_email: "sample@cashfree.com",
//           beneficiary_phone: "9876543210",
//           beneficiary_country_code: "+91",
//           beneficiary_address: "177A Bleecker Street",
//           beneficiary_city: "New York City",
//           beneficiary_state: "New York",
//           beneficiary_postal_code: "560011"
//         }
//       };

//       console.log("📥 Using Hardcoded Input Data:", JSON.stringify(data, null, 2));

//       // ✅ Generate signature (signature auth method)
//       const { signature, ts } = buildCfSignatureWithPublicKey(
//         CF_CLIENT_ID,
//         CF_PUBLIC_KEY_PEM
//       );

//       // ✅ API Call
//       console.log("🌐 Sending request to Cashfree v1 Add Beneficiary API...");
//       const addBeneRes = await axios.post(
//         "https://api.cashfree.com/payout/beneficiary",
//         data,
//         {
//           headers: {
//             "Content-Type": "application/json",
//             "x-client-id": CF_CLIENT_ID,
//             "X-Client-Secret": CF_CLIENT_SECRET,
//             'x-api-version': '2024-01-01',
//             "X-Cf-Signature": signature,
//             "X-Cf-Timestamp": ts,
//           },
//         }
//       );

//       console.log("📨 Response from Cashfree:", JSON.stringify(addBeneRes.data, null, 2));
//       if (addBeneRes.data.beneficiary_status === "VERIFIED") {
//         console.log("✅ Beneficiary is VERIFIED and available for payouts.");
//       } else if (addBeneRes.data.beneficiary_status === "INVALID") {
//         console.error("❌ Beneficiary is INVALID.");
//       } else if (addBeneRes.data.beneficiary_status === "INITIATED") {
//         console.warn("⏳ Beneficiary verification INITIATED.");
//       } else if (addBeneRes.data.beneficiary_status === "CANCELLED") {
//         console.error("⚠️ Beneficiary verification CANCELLED.");
//       } else if (addBeneRes.data.beneficiary_status === "FAILED") {
//         console.error("❌ Beneficiary verification FAILED.");
//       } else if (addBeneRes.data.beneficiary_status === "DELETED") {
//         console.error("🗑️ Beneficiary has been DELETED.");
//       } else {
//         console.error("⚠️ Unknown beneficiary_status:", addBeneRes.data.beneficiary_status);
//       }


//     } catch (error) {
//       console.error("❌ Exception in addbenetest:", error.response?.data || error.message);
//       throw new Error(error.response?.data?.message || error.message);
//     }

//     return null;
//   });




/**---------------------------Email Triggering Funtions------------------- */

//function 10: Welcome email to new users
exports.sendWelcomeEmailOnUserCreation = onDocumentCreated("Users/{userId}", async (event) => {
  if (!event.data) {
    console.log("No user data found.");
    return;
  }

  const user = event.data.data(); // Extract Firestore document data

  if (!user || !user.email) {
    console.log("No email found for the new user.");
    return;
  }

  const emailData = {
    sender: { email: "info@imagivite.in", name: "turf" },
    to: [{ email: user.email, name: user.name || "User" }],
    subject: "Welcome to Our App!",
    htmlContent: `<h1>Welcome ${user.name || "User"}!</h1>
                  <p>Thank you for joining our platform. We're excited to have you!</p>`,
  };

  try {
    await axios.post("https://api.brevo.com/v3/smtp/email", emailData, {
      headers: {
        "api-key": BREVO_API_KEY,
        "Content-Type": "application/json",
      },
    });

    console.log(`✅ Welcome email sent to: ${user.email}`);
  } catch (error) {
    console.error("❌ Error sending welcome email:", error.response?.data || error.message);
  }
});

//function 11: Turf Booking Email to users
exports.sendTurfBookingEmail = onDocumentCreated("Bookings-History/{bookingId}", async (event) => {
  const booking = event.data.data();

  if (!booking) {
    console.error("No booking data found.");
    return;
  }

  const email = booking.user_id;
  const bookedSlots = booking.booked_slots
    .map((slot, index) => `Slot ${index + 1}: ${slot.start_time} - ${slot.end_time}`)
    .join("<br>"); // Using <br> for HTML formatting

  const emailContent = `
      <p>Hi ${email},</p>
      <p>Thank you for booking at our turf!</p>
  
      <h3>Booking Details:</h3>
      <hr>
      <p><strong>Turf ID:</strong> ${booking.turf_id}</p>
      <p><strong>Date:</strong> ${booking.date.toDate().toLocaleDateString()}</p>
      <p><strong>Slots:</strong><br> ${bookedSlots}</p>
      <p><strong>Total Amount:</strong> ₹${booking.total_amount}</p>
      <p><strong>Paid Amount:</strong> ₹${booking.paid_amount}</p>
      <p><strong>Pending Amount:</strong> ₹${booking.pending_amount}</p>
      <p><strong>Payment Status:</strong> ${booking.is_pay ? "Paid" : "Pending"}</p>
      <p><strong>Booking Status:</strong> ${booking.status}</p>
  
      <p>Regards,<br>Turf Booking Team</p>
    `;

  try {
    const response = await axios.post("https://api.brevo.com/v3/smtp/email", {
      sender: { email: "info@imagivite.in", name: "turf" },
      to: [{ email, name: email || "User" }],
      subject: "Your Turf Booking Confirmation",
      htmlContent: emailContent, // Use HTML content
    }, {
      headers: {
        "api-key": BREVO_API_KEY,
        "Content-Type": "application/json",
      },
    });

    console.log(`Booking email sent to ${email}`, response.data);
  } catch (error) {
    console.error("Error sending email:", error.response?.data || error.message);
  }
});

//function 12: Send email to owner when a turf is added in Turfs collection
exports.sendTurfAddedEmail = onDocumentCreated("Turfs/{turfId}", async (event) => {
  const turf = event.data.data();

  if (!turf || !turf.owner_email) {
    console.error("No owner email found for the new turf.");
    return;
  }

  const email = turf.owner_email;
  const emailContent = `
    <p>Hi ${email},</p>
    <p>Your turf <strong>${turf.name || "New Turf"}</strong> has been successfully added to our platform!</p>

    <h3>Turf Details:</h3>
    <hr>
    <p><strong>Turf Name:</strong> ${turf.name || "N/A"}</p>
    <p><strong>Location:</strong> ${turf.location || "N/A"}</p>
    <p><strong>Added Date:</strong> ${new Date().toLocaleDateString()}</p>

    <p>Thank you for joining us! We look forward to helping you manage your turf bookings efficiently.</p>

    <p>Regards,<br>Turf Management Team</p>
  `;

  try {
    const response = await axios.post(
      "https://api.brevo.com/v3/smtp/email",
      {
        sender: { email: "info@imagivite.in", name: "turf" },
        to: [{ email, name: turf.owner_name || "Turf Owner" }],
        subject: "Your Turf Has Been Added!",
        htmlContent: emailContent,
      },
      {
        headers: {
          "api-key": BREVO_API_KEY,
          "Content-Type": "application/json",
        },
      }
    );

    console.log(`Turf added email sent to ${email}`, response.data);
  } catch (error) {
    console.error("Error sending email:", error.response?.data || error.message);
  }
});

/**---------------------------Push Notificatoins------------------- */

exports.sendBookingNotification = onDocumentCreated("Bookings-History/{bookingId}", async (event) => {
  const bookingData = event.data.data(); // Fetch the created document data
  if (!bookingData) {
    console.log("No booking data found.");
    return null;
  }

  const userEmail = bookingData.user_id; // Assuming 'user_id' contains the email
  const amount = bookingData.paid_amount; // Assuming 'user_id' contains the email

  if (!userEmail) {
    console.log("User email is missing.");
    return null;
  }

  try {
    // Fetch FCM token from 'Users' collection
    const userSnapshot = await admin.firestore()
      .collection("Users")
      .where("email", "==", userEmail)
      .get();

    if (userSnapshot.empty) {
      console.log("No matching user found for email:", userEmail);
      return null;
    }

    const userData = userSnapshot.docs[0].data();
    const fcmToken = userData.fcm_token;

    if (!fcmToken) {
      console.log("FCM Token is missing for user:", userEmail);
      return null;
    }

    // Construct the notification payload
    const message = {
      notification: {
        title: "Booking Confirmed! ✅",
        body: `Your payment of ₹${amount} was successful, and your booking has been confirmed. 🎉`,
      },
      token: fcmToken,
    };

    // Send the push notification
    await admin.messaging().send(message);
    console.log("Notification sent successfully to:", userEmail);
  } catch (error) {
    console.error("Error sending notification:", error);
  }

  return null;
});

exports.sendTeamBookingNotification = onDocumentCreated("TeamRegisterPayments/{registerId}", async (event) => {
  const bookingData = event.data.data(); // Fetch the created document data
  if (!bookingData) {
    console.log("No Registered data found.");
    return null;
  }

  const userEmail = bookingData.email;
  const amount = bookingData.paidAmount; // Get the paid amount

  if (!userEmail) {
    console.log("User email is missing.");
    return null;
  }

  try {
    // Fetch FCM token from 'Users' collection
    const userSnapshot = await admin.firestore()
      .collection("Users")
      .where("email", "==", userEmail)
      .get();

    if (userSnapshot.empty) {
      console.log("No matching user found for email:", userEmail);
      return null;
    }

    const userData = userSnapshot.docs[0].data();
    const fcmToken = userData.fcm_token;

    if (!fcmToken) {
      console.log("FCM Token is missing for user:", userEmail);
      return null;
    }

    // Construct the notification payload
    const message = {
      notification: {
        title: "Team Registration Confirmed! ✅",
        body: `Your payment of ₹${amount} was successful, and your registration has been confirmed. 🎉`,
      },
      token: fcmToken,
    };

    // Send the push notification
    await admin.messaging().send(message);
    console.log("Notification sent successfully to:", userEmail);
  } catch (error) {
    console.error("Error sending notification:", error);
  }

  return null;
});



const messages = [
  "🌟 A great game is waiting for you! Book your turf now! 🏆",
  "⚽ Your next match is just a booking away! Get ready to play! 🏅",
  "🎉 Exciting games await! Grab your slot on the turf today! 🏏",
  "🔥 Stay ahead of the game! Your perfect turf awaits! 🏟️",
  "🏀 Ready to shoot some hoops? Secure your turf and enjoy! 🎯",
];

// Function to check and send notifications
const sendScheduledNotifications = async (timeOfDay) => {
  try {
    const db = admin.firestore();
    const now = new Date();
    const today = new Date(now.getFullYear(), now.getMonth(), now.getDate());

    // Check if notifications were already sent today for this time
    const notificationLogRef = db.collection("NotificationLogs").doc(today.toISOString().split('T')[0]);
    const logDoc = await notificationLogRef.get();

    if (logDoc.exists && logDoc.data()[timeOfDay] === true) {
      console.log(`Notifications already sent for ${timeOfDay} today.`);
      return null;
    }

    const usersSnapshot = await db.collection("Users").get();

    if (usersSnapshot.empty) {
      console.log("No users found.");
      return null;
    }

    const messagesToSend = [];
    const batch = db.batch();

    usersSnapshot.forEach((doc) => {
      const userData = doc.data();
      const fcmToken = userData.fcm_token;

      if (fcmToken) {
        const randomMessage = messages[Math.floor(Math.random() * messages.length)];

        messagesToSend.push({
          notification: {
            title: timeOfDay === 'morning'
              ? "Morning Turf Reminder! ⚽"
              : "Evening Turf Reminder! 🏟️",
            body: randomMessage,
          },
          token: fcmToken,
        });
      }
    });

    if (messagesToSend.length > 0) {
      // Mark as sent in the log
      batch.set(notificationLogRef, {
        [timeOfDay]: true,
        lastUpdated: admin.firestore.FieldValue.serverTimestamp()
      }, { merge: true });

      await batch.commit();

      // Send notifications
      await Promise.all(messagesToSend.map((msg) => admin.messaging().send(msg)));
      console.log(`${timeOfDay} notifications sent successfully at ${new Date().toLocaleTimeString()}`);
    } else {
      console.log("No valid FCM tokens found.");
    }
  } catch (error) {
    console.error(`Error sending ${timeOfDay} notifications:`, error);
  }

  return null;
};

// Schedule the function to run at 9 AM
exports.morningTurfReminder = onSchedule("0 9 * * *", async () => {
  console.log("Attempting to send morning notifications at 9 AM...");
  await sendScheduledNotifications('morning');
});

// Schedule the function to run at 6 PM
exports.eveningTurfReminder = onSchedule("0 18 * * *", async () => {
  console.log("Attempting to send evening notifications at 6 PM...");
  await sendScheduledNotifications('evening');
});



exports.sendTicketNotification = onDocumentCreated("Tickets/{ticketId}", async (event) => {
  const ticketData = event.data.data();

  if (!ticketData) {
    console.log("No ticket data found.");
    return null;
  }

  const userEmail = ticketData.from_email; // Get the user's email from the ticket

  if (!userEmail) {
    console.log("User email is missing in ticket data.");
    return null;
  }

  try {
    // Fetch the user document where email matches
    const userSnapshot = await admin.firestore()
      .collection("Users")
      .where("email", "==", userEmail)
      .get();

    if (userSnapshot.empty) {
      console.log("No matching user found for email:", userEmail);
      return null;
    }

    const userData = userSnapshot.docs[0].data();
    const fcmToken = userData.fcm_token; // Get the FCM token

    if (!fcmToken) {
      console.log("FCM Token is missing for user:", userEmail);
      return null;
    }

    // Construct the notification payload
    const message = {
      notification: {
        title: "Ticket Raised 🎫",
        body: "Your ticket has been created. Status: Open 🔵",
      },
      token: fcmToken,
    };

    // Send the push notification
    await admin.messaging().send(message);
    console.log("Notification sent successfully to:", userEmail);
  } catch (error) {
    console.error("Error sending notification:", error);
  }

  return null;
});


exports.notifyTicketClosed = onDocumentUpdated("Tickets/{ticketId}", async (event) => {
  const beforeData = event.data.before.data(); // Data before update
  const afterData = event.data.after.data(); // Data after update

  if (!beforeData || !afterData) {
    console.log("Ticket data is missing.");
    return null;
  }

  // Check if status changed to "Closed"
  if (beforeData.status !== "Closed" && afterData.status === "Closed") {
    const userEmail = afterData.from_email; // Get the user's email from the ticket

    if (!userEmail) {
      console.log("User email is missing in ticket data.");
      return null;
    }

    try {
      // Fetch the user document where email matches
      const userSnapshot = await admin.firestore()
        .collection("Users")
        .where("email", "==", userEmail)
        .get();

      if (userSnapshot.empty) {
        console.log("No matching user found for email:", userEmail);
        return null;
      }

      const userData = userSnapshot.docs[0].data();
      const fcmToken = userData.fcm_token; // Get the FCM token

      if (!fcmToken) {
        console.log("FCM Token is missing for user:", userEmail);
        return null;
      }

      // Construct the notification payload
      const message = {
        notification: {
          title: "Ticket Closed ✅",
          body: "Your ticket has been resolved and is now closed.",
        },
        token: fcmToken,
      };

      // Send the push notification
      await admin.messaging().send(message);
      console.log("Notification sent successfully to:", userEmail);
    } catch (error) {
      console.error("Error sending notification:", error);
    }
  }

  return null;
});



const { getFirestore, FieldValue } = require('firebase-admin/firestore');


exports.updateTurfRevenue = onDocumentCreated('Bookings-History/{bookingId}', async (event) => {
  try {
    const bookingData = event.data.data();
    const turfId = bookingData.turf_id;
    const db = getFirestore();
    const now = new Date();

    // Date ranges for daily calculation
    const todayStart = new Date(now.getFullYear(), now.getMonth(), now.getDate());
    const todayEnd = new Date(todayStart);
    todayEnd.setDate(todayEnd.getDate() + 1);

    // Date ranges for monthly calculation
    const monthStart = new Date(now.getFullYear(), now.getMonth(), 1);
    const monthEnd = new Date(now.getFullYear(), now.getMonth() + 1, 1);

    // Get the turf document to check last update time
    const turfRef = db.collection('Turfs').doc(turfId);
    const turfDoc = await turfRef.get();
    const turfData = turfDoc.data();

    // Check if we need to reset daily revenue (either first update of the day or every 30 minutes)
    let shouldResetDaily = false;
    const currentMonth = `${now.getFullYear()}-${(now.getMonth() + 1).toString().padStart(2, '0')}`;

    if (!turfData || !turfData.revenue_updated_at) {
      shouldResetDaily = true;
    } else {
      const lastUpdated = turfData.revenue_updated_at.toDate();
      const thirtyMinutesAgo = new Date(now.getTime() - 30 * 60 * 1000);

      // Reset if:
      // 1. It's a new day (last update was before today)
      // 2. OR it's been more than 30 minutes since last update
      // 3. OR the month has changed (new current_month)
      shouldResetDaily = lastUpdated < todayStart ||
        lastUpdated < thirtyMinutesAgo ||
        turfData.current_month !== currentMonth;
    }

    try {
      // Get all bookings for this turf
      const allBookings = await db.collection('Bookings-History')
        .where('turf_id', '==', turfId)
        .get();

      let dailyTotal = 0;
      let monthlyTotal = 0;

      allBookings.forEach(doc => {
        const docData = doc.data();
        // Skip if payment_id is "Offline_mode"
        if (docData.payment_id === "Offline_mode") {
          return;
        }

        const docCreatedAt = doc.createTime.toDate();
        const amount = parseFloat(docData.paid_amount) || 0;

        // Add to monthly total if created this month
        if (docCreatedAt >= monthStart && docCreatedAt < monthEnd) {
          monthlyTotal += amount;
        }

        // Only add to daily total if created today AND we're not resetting
        // (if we're resetting, we'll calculate fresh from the database)
        if (!shouldResetDaily && docCreatedAt >= todayStart && docCreatedAt < todayEnd) {
          dailyTotal += amount;
        }
      });

      // Format totals
      dailyTotal = Number(dailyTotal.toFixed(2));
      monthlyTotal = Number(monthlyTotal.toFixed(2));

      // Update turf document
      await turfRef.update({
        'today_revenue': shouldResetDaily ? 0 : dailyTotal,
        'monthly_revenue': monthlyTotal,
        'revenue_updated_at': FieldValue.serverTimestamp(),
        'current_month': currentMonth
      });

      console.log(`Updated revenue for turf ${turfId}: Daily $${shouldResetDaily ? 0 : dailyTotal} | Monthly $${monthlyTotal}`);

      // If we reset, schedule a recalculation after 1 minute to get accurate daily total
      if (shouldResetDaily) {
        setTimeout(async () => {
          await recalculateDailyRevenue(turfId);
        }, 60000); // 1 minute delay
      }
    } catch (error) {
      console.error('Error processing bookings:', error);
      throw error;
    }
  } catch (error) {
    console.error('Error in updateTurfRevenue:', error);
    throw error;
  }
});

// Helper function to recalculate daily revenue after reset
async function recalculateDailyRevenue(turfId) {
  const db = getFirestore();
  const now = new Date();
  const todayStart = new Date(now.getFullYear(), now.getMonth(), now.getDate());
  const todayEnd = new Date(todayStart);
  todayEnd.setDate(todayEnd.getDate() + 1);

  try {
    const allBookings = await db.collection('Bookings-History')
      .where('turf_id', '==', turfId)
      .get();

    let dailyTotal = 0;

    allBookings.forEach(doc => {
      const docData = doc.data();
      if (docData.payment_id === "Offline_mode") return;

      const docCreatedAt = doc.createTime.toDate();
      const amount = parseFloat(docData.paid_amount) || 0;

      if (docCreatedAt >= todayStart && docCreatedAt < todayEnd) {
        dailyTotal += amount;
      }
    });

    dailyTotal = Number(dailyTotal.toFixed(2));

    await db.collection('Turfs')
      .doc(turfId)
      .update({
        'today_revenue': dailyTotal,
        'revenue_updated_at': FieldValue.serverTimestamp()
      });

    console.log(`Recalculated daily revenue for turf ${turfId}: $${dailyTotal}`);
  } catch (error) {
    console.error('Error in recalculateDailyRevenue:', error);
  }
}


// -------start---------cashfree payout functions---------------------

// Helper for signature creation function for PAYOUT
function buildCfPayoutSignature(clientId, publicKeyPem) {
  const ts = Math.floor(Date.now() / 1000).toString();
  const payload = `${clientId}.${ts}`;
  
  try {
    const signature = crypto.publicEncrypt(
      {
        key: publicKeyPem,
        padding: crypto.constants.RSA_PKCS1_OAEP_PADDING,
        oaepHash: 'sha256'
      },
      Buffer.from(payload, "utf8")
    ).toString("base64");

    return { signature, ts };
  } catch (error) {
    console.error("❌ Payout signature generation failed:", error);
    throw new Error("Payout signature generation failed: " + error.message);
  }
}

// Fixed getCashfreePayoutToken function for PAYOUT
async function getCashfreePayoutToken() {
  try {
    console.log("🔑 Getting Cashfree Payout token...");
    console.log("Using Payout Client ID:", PAYOUT_CLIENT_ID);
    
    // Cashfree Payout API uses different authentication
    const response = await axios.post(
      "https://payout-api.cashfree.com/payout/v1/authorize",
      {},
      {
        headers: {
          "Content-Type": "application/json",
          "X-Client-Id": PAYOUT_CLIENT_ID,
          "X-Client-Secret": PAYOUT_CLIENT_SECRET,
        },
        timeout: 10000,
      }
    );

    console.log("🔑 Payout auth response:", JSON.stringify(response.data, null, 2));

    if (response.data && response.data.status === "SUCCESS" && response.data.data && response.data.data.token) {
      console.log("✅ Payout token retrieved successfully");
      return response.data.data.token;
    } else {
      console.error("❌ Payout token not found in response");
      console.error("Response:", response.data);
      return null;
    }
  } catch (error) {
    console.error("❌ Payout auth error:", {
      message: error.message,
      response: error.response?.data,
      status: error.response?.status,
      headers: error.response?.headers
    });
    
    // More detailed error information
    if (error.response) {
      const status = error.response.status;
      const data = error.response.data;
      
      if (status === 401) {
        console.error("❌ Authentication failed - Check your Payout credentials");
        console.error("Ensure you're using Payout credentials, not Payment Gateway credentials");
      } else if (status === 403) {
        console.error("❌ Forbidden - Check if Payouts are enabled in your Cashfree account");
      } else if (status === 404) {
        console.error("❌ Endpoint not found - Check API URL");
      }
    }
    
    return null;
  }
}

exports.testPayoutCredentials = functions.https.onRequest(async (req, res) => {
  res.set('Access-Control-Allow-Origin', '*');
  
  try {
    console.log("🧪 Testing Payout Credentials...");
    
    const testData = {
      payoutClientId: PAYOUT_CLIENT_ID,
      payoutClientSecret: PAYOUT_CLIENT_SECRET ? "***" + PAYOUT_CLIENT_SECRET.slice(-4) : "NOT_SET",
      payoutPublicKeyLength: PAYOUT_PUBLIC_KEY_PEM?.length || 0
    };

    console.log("Credentials:", testData);

    // Test authentication
    const token = await getCashfreePayoutToken();
    
    if (token) {
      return res.status(200).json({
        status: "SUCCESS",
        message: "Payout authentication successful",
        tokenReceived: true,
        credentials: {
          clientId: PAYOUT_CLIENT_ID,
          clientSecretConfigured: !!PAYOUT_CLIENT_SECRET,
          publicKeyConfigured: !!PAYOUT_PUBLIC_KEY_PEM
        }
      });
    } else {
      return res.status(500).json({
        status: "ERROR",
        message: "Payout authentication failed",
        tokenReceived: false,
        credentials: testData,
        suggestions: [
          "1. Ensure you're using Payout credentials (not Payment Gateway)",
          "2. Check if Payouts are enabled in your Cashfree dashboard",
          "3. Verify your Client ID and Secret are correct",
          "4. Ensure your IP is whitelisted in Cashfree",
          "5. Check if your account is fully verified"
        ]
      });
    }
    
  } catch (error) {
    console.error("❌ Payout test failed:", error);
    return res.status(500).json({
      status: "ERROR",
      message: "Test failed: " + error.message
    });
  }
});

// Updated addCashfreeBeneficiary function - Removes old conflicting data
exports.addCashfreeBeneficiary = functions.https.onRequest(async (req, res) => {
  // Set CORS headers
  res.set("Access-Control-Allow-Origin", "*");
  res.set("Access-Control-Allow-Methods", "POST, OPTIONS");
  res.set("Access-Control-Allow-Headers", "Content-Type");

  // Handle preflight request
  if (req.method === "OPTIONS") {
    return res.status(200).send();
  }

  // Only allow POST requests
  if (req.method !== "POST") {
    return res.status(405).json({
      status: "ERROR",
      message: "Method not allowed",
    });
  }

  try {
    // Validate required fields
    const requiredFields = [
      "bene_id",
      "account_name", 
      "acc_email",
      "acc_phone",
      "account_number",
      "ifsc",
    ];

    const missingFields = requiredFields.filter((field) => {
      const value = req.body[field];
      return value === undefined || value === null || value.toString().trim() === "";
    });

    if (missingFields.length > 0) {
      return res.status(400).json({
        status: "ERROR",
        message: `Missing required fields: ${missingFields.join(", ")}`,
      });
    }

    console.log("📦 Processing beneficiary addition:", req.body);

    const {
      bene_id,
      account_name,
      account_number,
      ifsc,
      address,
      city,
      state,
      pin,
      acc_email,
      acc_phone
    } = req.body;

    // Find the user document
    const userSnapshot = await admin.firestore()
      .collection('Users')
      .where('email', '==', acc_email)
      .limit(1)
      .get();

    if (userSnapshot.empty) {
      return res.status(404).json({
        status: "ERROR",
        message: "User not found",
      });
    }

    const userDoc = userSnapshot.docs[0];
    const docId = userDoc.id;

    // Prepare Firestore data - ONLY use NEW field names and remove old ones
    const firestoreData = {
      // Remove old conflicting fields
      'account_name': admin.firestore.FieldValue.delete(),
      'account_number': admin.firestore.FieldValue.delete(),
      'ifsc': admin.firestore.FieldValue.delete(),
      
      // Use only new consistent field names
      'beneficiary_id': bene_id,
      'beneficiary_name': account_name.trim(),
      'bank_account_number': account_number.trim(),
      'bank_ifsc': ifsc.trim().toUpperCase(),
      'beneficiary_address': (address || "").trim(),
      'beneficiary_city': (city || "").trim(),
      'beneficiary_state': (state || "").trim(),
      'beneficiary_postal_code': (pin || "").toString().trim(),
      'beneficiary_email': acc_email.trim(),
      'beneficiary_phone': acc_phone.toString().replace(/\D/g, '').substring(0, 10),
      'beneficiary_country_code': '+91',
      'bank_name': 'Bank', // You might want to fetch this from IFSC
      
      'updated_at': admin.firestore.FieldValue.serverTimestamp(),
    };

    console.log("💾 Saving to Firestore (cleaned):", firestoreData);

    // Update Firestore with the user data
    await admin.firestore()
      .collection('Users')
      .doc(docId)
      .update(firestoreData);

    console.log("✅ Firestore updated successfully for user:", acc_email);

    return res.status(200).json({
      status: "SUCCESS",
      message: "Bank details saved successfully!",
      data: {
        bene_id: bene_id,
        status: "SAVED_IN_FIRESTORE",
        firestore_doc_id: docId,
        note: "Old conflicting fields removed, using consistent new field names"
      }
    });

  } catch (error) {
    console.error("❌ Error processing beneficiary:", error);

    return res.status(500).json({
      status: "ERROR",
      message: "Internal server error: " + error.message,
    });
  }
});

exports.updateCashfreeBeneficiary = functions.https.onRequest(async (req, res) => {
  // Set CORS headers
  res.set("Access-Control-Allow-Origin", "*");
  res.set("Access-Control-Allow-Methods", "POST, OPTIONS");
  res.set("Access-Control-Allow-Headers", "Content-Type");

  // Handle preflight request
  if (req.method === "OPTIONS") {
    return res.status(200).send();
  }

  // Only allow POST requests
  if (req.method !== "POST") {
    return res.status(405).json({
      status: "ERROR",
      message: "Method not allowed",
    });
  }

  try {
    // Validate required fields
    const requiredFields = [
      "bene_id",
      "account_name",
      "acc_email", 
      "acc_phone",
      "account_number",
      "ifsc",
    ];

    const missingFields = requiredFields.filter((field) => {
      const value = req.body[field];
      return value === undefined || value === null || value.toString().trim() === "";
    });

    if (missingFields.length > 0) {
      return res.status(400).json({
        status: "ERROR",
        message: `Missing required fields: ${missingFields.join(", ")}`,
      });
    }

    // Get payout token
    const token = await getCashfreePayoutToken();
    if (!token) {
      console.error("❌ No payout token available, aborting beneficiary addition.");
      return res.status(500).json({
        status: "ERROR",
        message: "Payout authentication failed - could not obtain token",
      });
    }
    console.log("✅ Cashfree payout token retrieved");

    // Prepare beneficiary payload
    const beneficiaryPayload = {
      beneId: req.body.bene_id.toString().trim(),
      name: req.body.account_name.trim(),
      email: req.body.acc_email.trim(),
      phone: req.body.acc_phone.toString().replace(/\D/g, "").substring(0, 10),
      bankAccount: req.body.account_number.toString().trim(),
      ifsc: req.body.ifsc.trim().toUpperCase(),
      address1: (req.body.address || "").trim(),
      city: (req.body.city || "").trim(),
      state: (req.body.state || "").trim(),
      pincode: (req.body.pin || "").toString().trim(),
    };

    console.log("Beneficiary payload:", beneficiaryPayload);

    // Add beneficiary to Cashfree Payout
    const addBeneRes = await axios.post(
      "https://payout-api.cashfree.com/payout/v1/updateCashfreeBeneficiary",
      beneficiaryPayload,
      {
        headers: {
          "Content-Type": "application/json",
          "Authorization": `Bearer ${token}`,
          "X-Client-Id": PAYOUT_CLIENT_ID,
          "X-Client-Secret": PAYOUT_CLIENT_SECRET,
        },
        timeout: 10000,
      }
    );

    console.log("Add Beneficiary Response:", addBeneRes.data);

    if (addBeneRes.data.status === "SUCCESS" || addBeneRes.data.subCode === "200") {
      return res.status(200).json({
        status: "SUCCESS",
        message: "Beneficiary added successfully to Cashfree Payout",
        data: addBeneRes.data,
      });
    } else {
      return res.status(400).json({
        status: "ERROR",
        message: addBeneRes.data.message || "Failed to add beneficiary to Cashfree Payout",
        data: addBeneRes.data,
      });
    }
  } catch (error) {
    console.error("Error adding beneficiary to payout:", error.response?.data || error.message);

    if (error.response) {
      return res.status(error.response.status).json({
        status: "ERROR",
        message: error.response.data?.message || "Cashfree Payout API error",
        data: error.response.data,
      });
    } else {
      return res.status(500).json({
        status: "ERROR",
        message: "Internal server error: " + error.message,
      });
    }
  }
});

// Add this function to check Cashfree account status
exports.checkCashfreeAccountStatus = functions.https.onRequest(async (req, res) => {
  res.set('Access-Control-Allow-Origin', '*');
  
  try {
    console.log("🔍 Checking Cashfree account status...");
    
    // Test basic connectivity to Cashfree
    const testResponse = await axios.get('https://api.cashfree.com/payout/v1/health', {
      headers: {
        'X-Client-Id': CF_CLIENT_ID,
        'X-Client-Secret': CF_CLIENT_SECRET,
      },
      timeout: 10000
    });

    console.log("🏥 Health check response:", testResponse.data);
    
    return res.status(200).json({
      status: "SUCCESS",
      message: "Cashfree service is reachable",
      health: testResponse.data
    });
    
  } catch (error) {
    console.error("❌ Health check failed:", error.response?.data || error.message);
    
    return res.status(500).json({
      status: "ERROR",
      message: "Cashfree service unreachable or credentials invalid",
      error: error.response?.data || error.message,
      suggestions: [
        "Check if your Cashfree account has payouts enabled",
        "Verify you're using PRODUCTION credentials in PRODUCTION environment",
        "Ensure your IP is whitelisted in Cashfree dashboard",
        "Contact Cashfree support if account verification is pending"
      ]
    });
  }
});

// Update your credentials section - ADD THIS
exports.getCashfreeCredentialsInfo = functions.https.onRequest(async (req, res) => {
  res.set('Access-Control-Allow-Origin', '*');
  
  const pgCredentials = {
    clientId: PG_CLIENT_ID,
    clientSecret: PG_CLIENT_SECRET,
    environment: "PRODUCTION",
    type: "PAYMENT_GATEWAY"
  };

  // Payout credentials are DIFFERENT from PG credentials!
  const payoutCredentials = {
    clientId: "YOUR_PAYOUT_CLIENT_ID", // This will be different
    clientSecret: "YOUR_PAYOUT_CLIENT_SECRET", // This will be different  
    environment: "PRODUCTION",
    type: "PAYOUT"
  };

  return res.status(200).json({
    currentCredentials: pgCredentials,
    note: "You are currently using PAYMENT GATEWAY credentials for PAYOUTS API",
    issue: "Payment Gateway and Payout credentials are SEPARATE in Cashfree",
    solution: [
      "1. Login to Cashfree PRODUCTION dashboard",
      "2. Go to Payouts section (not Payment Gateway)",
      "3. Generate Payout-specific credentials",
      "4. Update the CF_CLIENT_ID and CF_CLIENT_SECRET constants"
    ],
    dashboardUrls: {
      sandbox: "https://api.cashfree.com/",
      production: "https://api.cashfree.com/"
    }
  });
});


// Temporary function to test with PG API
exports.testPayoutWithPG = functions.https.onRequest(async (req, res) => {
  res.set('Access-Control-Allow-Origin', '*');
  
  try {
    console.log("🔄 Testing payout using Payment Gateway API...");
    
    // Use PG credentials (which we know work)
    const pgClientId = PG_CLIENT_ID;
    const pgClientSecret = PG_CLIENT_SECRET;
    
    // Test PG authentication
    const pgAuth = await axios.post(
      "https://api.cashfree.com/pg/orders",
      {
        order_amount: "1.00",
        order_currency: "INR",
        customer_details: {
          customer_id: "test_customer",
          customer_email: "test@example.com",
          customer_phone: "9999999999"
        }
      },
      {
        headers: {
          "Content-Type": "application/json",
          "x-client-id": pgClientId,
          "x-client-secret": pgClientSecret,
          "x-api-version": "2022-09-01"
        },
        timeout: 10000
      }
    );

    console.log("✅ PG API works:", pgAuth.data);
    
    return res.status(200).json({
      status: "SUCCESS", 
      message: "Payment Gateway API is working",
      data: pgAuth.data,
      conclusion: "Your PG credentials are valid, but you need SEPARATE Payout credentials"
    });

  } catch (error) {
    console.error("❌ PG test failed:", error.response?.data || error.message);
    
    return res.status(500).json({
      status: "ERROR",
      message: "Even PG API failed",
      error: error.response?.data || error.message
    });
  }
});

// Add this function to debug the authentication
exports.debugCashfreeAuth = functions.https.onRequest(async (req, res) => {
  res.set('Access-Control-Allow-Origin', '*');
  
  try {
    console.log("🔑 Testing Cashfree authentication...");
    
    // Test 1: Check credentials
    console.log("Credentials:", {
      clientId: CF_CLIENT_ID,
      clientSecret: CF_CLIENT_SECRET ? "***" + CF_CLIENT_SECRET.slice(-4) : "NOT_SET",
      publicKeyLength: CF_PUBLIC_KEY_PEM?.length
    });

    // Test 2: Generate signature
    const { signature, ts } = buildCfSignatureWithPublicKey(CF_CLIENT_ID, CF_PUBLIC_KEY_PEM);
    console.log("Signature generated:", !!signature);
    console.log("Timestamp:", ts);

    // Test 3: Try authentication with detailed logging
    console.log("📤 Sending auth request to:", "https://api.cashfree.com/payout/v1/authorize");
    
    const authResponse = await axios.post(
      "https://api.cashfree.com/payout/v1/authorize",
      {},
      {
        headers: {
          "Content-Type": "application/json",
          "X-Client-Id": CF_CLIENT_ID,
          "X-Client-Secret": CF_CLIENT_SECRET,
          "X-Cf-Signature": signature,
          "X-Cf-Timestamp": ts,
        },
        timeout: 10000,
      }
    );

    console.log("🔑 Auth response:", JSON.stringify(authResponse.data, null, 2));
    
    return res.status(200).json({
      status: "SUCCESS",
      message: "Authentication successful",
      data: authResponse.data
    });

  } catch (error) {
    console.error("❌ Authentication failed:", {
      message: error.message,
      response: error.response?.data,
      status: error.response?.status,
      headers: error.response?.headers
    });

    return res.status(500).json({
      status: "ERROR",
      message: "Authentication failed",
      error: error.message,
      response: error.response?.data,
      statusCode: error.response?.status
    });
  }
});


// Helper for creating turf transfers
async function getTurfTransfers() {
  try {
    console.log("📋 Fetching turf documents from Firestore...");

    const snapshot = await admin.firestore().collection("Turfs").get();

    console.log(`📊 Found ${snapshot.size} turf documents`);

    if (snapshot.empty) {
      console.warn("⚠️ No Turf documents found.");
      return { transfers: [], processedTurfIds: [] };
    }

    const transfersMap = new Map();
    const processedTurfIds = [];
    let validTransfers = 0;
    let skippedTransfers = 0;

    snapshot.forEach((doc) => {
      const data = doc.data();
      const beneId = data.bene_id;
      const revenueAmount = data.today_revenue || 0;
      const turf_id = data.turf_id;

      console.log(`🏟️ Processing turf ${doc.id}:`, {
        beneId: beneId,
        revenue: revenueAmount,
        turf_id: turf_id,
        hasAccount: !!data.account_number,
        hasIFSC: !!data.ifsc,
        accountName: data.account_name || 'Not provided'
      });

      if (!beneId) {
        console.warn(`⚠️ Turf ${doc.id} missing beneficiary_id, skipping...`);
        skippedTransfers++;
        return;
      }

      if (!data.account_number || !data.ifsc) {
        console.warn(`⚠️ Turf ${doc.id} missing bank details (account: ${data.account_number}, IFSC: ${data.ifsc}), skipping...`);
        skippedTransfers++;
        return;
      }

      if (revenueAmount > 0) {
        processedTurfIds.push(doc.id);
        if (transfersMap.has(beneId)) {
          const existing = transfersMap.get(beneId);
          existing.transfer_amount += revenueAmount;
          transfersMap.set(beneId, existing);
          console.log(`📈 Added ₹${revenueAmount} to existing transfer for bene ${beneId}`);
          validTransfers++;
        } else {
          const now = new Date();
          const dateStr = now.toLocaleDateString('en-US').replace(/\//g, ' ');
          transfersMap.set(beneId, {
            transfer_id: `TURF_${doc.id}_${Date.now()}`,
            transfer_amount: revenueAmount,
            turf_id: turf_id || "N/A",
            transfer_mode: "banktransfer",
            transfer_remarks: `Payout for ${data.name || "Unknown Turf"} on ${dateStr}`,
            beneficiary_details: {
              beneficiary_id: beneId,
              beneficiary_name: data.account_name || "Unknown",
              beneficiary_instrument_details: {
                bank_account_number: data.account_number || "",
                bank_ifsc: data.ifsc || "",
              },
              beneficiary_contact_details: {
                beneficiary_email: data.acc_email || "",
                beneficiary_phone: data.acc_phone || "",
                beneficiary_country_code: "+91",
                beneficiary_address: data.address || "NA",
                beneficiary_city: data.city || "NA",
                beneficiary_state: data.state || "NA",
                beneficiary_postal_code: data.pincode || "000000",
              },
            },
          });
          console.log(`🆕 Created new transfer for bene ${beneId}: ₹${revenueAmount}`);
          validTransfers++;
        }
      } else {
        console.log(`💤 Skipping turf ${doc.id} - zero revenue: ₹${revenueAmount}`);
        skippedTransfers++;
      }
    });

    const transfers = Array.from(transfersMap.values());

    console.log(`📦 Transfer summary:`, {
      totalTurfs: snapshot.size,
      validTransfers: validTransfers,
      skippedTransfers: skippedTransfers,
      finalTransfers: transfers.length
    });

    transfers.forEach((transfer, index) => {
      console.log(`   Transfer ${index + 1}: ₹${transfer.transfer_amount} to ${transfer.beneficiary_details.beneficiary_name}`);
    });

    return { transfers, processedTurfIds };
  } catch (error) {
    console.error("❌ Error in getTurfTransfers:", error);
    throw error;
  }
}

exports.initiateCashfreeBatchTransfer = functions.https.onRequest(async (req, res) => {
  // Enable CORS
  res.set('Access-Control-Allow-Origin', '*');
  res.set('Access-Control-Allow-Methods', 'POST, OPTIONS');
  res.set('Access-Control-Allow-Headers', 'Content-Type, Authorization');

  // Handle preflight
  if (req.method === 'OPTIONS') {
    return res.status(200).send();
  }

  // Only allow POST
  if (req.method !== 'POST') {
    return res.status(405).json({ error: 'Method not allowed' });
  }

  try {
    console.log("🔄 Starting Cashfree batch transfer...");
    
    const { batch_transfer_id, transfers } = req.body;

    // Validate input
    if (!batch_transfer_id || !transfers || !Array.isArray(transfers)) {
      return res.status(400).json({
        error: "Missing required fields: batch_transfer_id, transfers"
      });
    }

    // Get authentication token
    const token = await getCashfreePayoutToken();
    if (!token) {
      throw new Error('Failed to authenticate with Cashfree');
    }

    console.log(`📦 Processing ${transfers.length} transfers`);

    // Prepare payload
    const payload = {
      batch_transfer_id,
      batch_format: "BANK_ACCOUNT",
      transfers: transfers.map(transfer => ({
        transfer_id: transfer.transfer_id,
        transfer_amount: transfer.transfer_amount.toString(),
        transfer_mode: transfer.transfer_mode || "banktransfer",
        transfer_remarks: transfer.remarks || "Payout transfer",
        beneficiary_details: {
          beneficiary_id: transfer.beneficiary_details.beneficiary_id
        }
      }))
    };

    console.log("📤 Sending to Cashfree API...");

    // Generate signature
    const { signature, ts } = buildCfSignatureWithPublicKey(CF_CLIENT_ID, CF_PUBLIC_KEY_PEM);

    // Make API call
    const response = await axios.post(
      "https://api.cashfree.com/payout/transfers/batch",
      payload,
      {
        headers: {
          "Content-Type": "application/json",
          "Authorization": `Bearer ${token}`,
          "x-client-id": CF_CLIENT_ID,
          "x-client-secret": CF_CLIENT_SECRET,
          "x-api-version": "2024-01-01",
          "X-Cf-Signature": signature,
          "X-Cf-Timestamp": ts,
        },
        timeout: 30000
      }
    );

    console.log("✅ Cashfree API Response:", response.data);

    // Return success response
    return res.status(200).json({
      status: "SUCCESS",
      message: "Batch transfer initiated successfully",
      data: response.data
    });

  } catch (error) {
    console.error("❌ Batch transfer error:", {
      message: error.message,
      response: error.response?.data,
      status: error.response?.status
    });

    // Enhanced error handling
    let errorMessage = "Transfer failed";
    let statusCode = 500;

    if (error.response) {
      statusCode = error.response.status;
      errorMessage = error.response.data?.message || error.message;
      
      // Specific error cases
      if (statusCode === 401) {
        errorMessage = "Authentication failed - check your credentials and public key";
      } else if (statusCode === 400) {
        errorMessage = "Invalid request: " + (error.response.data?.message || "Check your input data");
      }
    } else if (error.code === 'ECONNREFUSED') {
      errorMessage = "Cannot connect to Cashfree API";
    }

    return res.status(statusCode).json({
      status: "ERROR",
      message: errorMessage,
      details: error.response?.data
    });
  }
});

exports.testCashfreeConfig = functions.https.onRequest(async (req, res) => {
  res.set('Access-Control-Allow-Origin', '*');
  
  try {
    // Test signature generation
    const { signature, ts } = buildCfSignatureWithPublicKey(CF_CLIENT_ID, CF_PUBLIC_KEY_PEM);
    
    // Test authentication
    const token = await getCashfreePayoutToken();
    
    return res.status(200).json({
      status: "SUCCESS",
      config: {
        clientId: CF_CLIENT_ID,
        publicKeyConfigured: !!CF_PUBLIC_KEY_PEM,
        publicKeyLength: CF_PUBLIC_KEY_PEM.length,
        signatureGenerated: !!signature,
        tokenReceived: !!token
      },
      message: "Configuration test completed"
    });
    
  } catch (error) {
    return res.status(500).json({
      status: "ERROR",
      message: "Configuration test failed: " + error.message,
      config: {
        clientId: CF_CLIENT_ID,
        publicKeyConfigured: !!CF_PUBLIC_KEY_PEM,
        publicKeyLength: CF_PUBLIC_KEY_PEM?.length || 0
      }
    });
  }
});

// Create batch transfers
async function createBatchTransfers(token, transfers) {
  console.log("🔄 Creating batch transfers...");

  if (!transfers || transfers.length === 0) {
    console.warn("⚠️ No transfers to process");
    return [];
  }

  const MAX_TRANSFERS_PER_BATCH = 500;
  const now = new Date();
  const todayStr = now.toISOString().slice(0, 10).replace(/-/g, "");
  const hhmm = now.toTimeString().slice(0, 5).replace(":", "");

  const batches = [];
  for (let i = 0; i < transfers.length; i += MAX_TRANSFERS_PER_BATCH) {
    batches.push(transfers.slice(i, i + MAX_TRANSFERS_PER_BATCH));
  }

  const results = [];
  console.log(`📦 Processing ${batches.length} batches with ${transfers.length} total transfers`);

  for (let i = 0; i < batches.length; i++) {
    const batchTransfers = batches[i];
    const batch_transfer_id = `BATCH_${todayStr}_${hhmm}_${i + 1}`;

    console.log(`\n🔄 Processing batch ${i + 1}/${batches.length} with ${batchTransfers.length} transfers`);

    const updatedTransfers = batchTransfers.map((t, idx) => ({
      ...t,
      transfer_id: `${batch_transfer_id}_T${idx + 1}`,
    }));

    const payload = {
      batch_transfer_id,
      batch_format: "BANK_ACCOUNT",
      transfers: updatedTransfers,
    };

    console.log("📤 Batch payload prepared");

    try {
      const { signature, ts } = buildCfSignatureWithPublicKey(CF_CLIENT_ID, CF_PUBLIC_KEY_PEM);

      console.log("🌐 Sending request to Cashfree API...");

      const res = await axios.post(
        "https://api.cashfree.com/payout/transfers/batch",
        payload,
        {
          headers: {
            "Content-Type": "application/json",
            "Authorization": `Bearer ${token}`,
            "X-Client-Id": CF_CLIENT_ID,
            "X-Client-Secret": CF_CLIENT_SECRET,
            "x-api-version": "2024-01-01",
            "X-Cf-Signature": signature,
            "X-Cf-Timestamp": ts,
          },
          timeout: 30000
        }
      );

      console.log(`✅ Batch ${i + 1} created successfully:`, {
        cfBatchId: res.data?.cf_batch_transfer_id,
        status: res.data?.status,
        transfers: res.data?.transfers?.length
      });

      results.push({
        success: true,
        batchId: batch_transfer_id,
        cfBatchId: res.data?.cf_batch_transfer_id,
        data: res.data,
      });
    } catch (err) {
      console.error(`❌ Batch ${i + 1} failed:`, {
        message: err.message,
        response: err.response?.data,
        status: err.response?.status
      });

      results.push({
        success: false,
        batchId: batch_transfer_id,
        error: err.response?.data || err.message,
        statusCode: err.response?.status
      });
    }
  }

  console.log(`🏁 Batch processing completed: ${results.filter(r => r.success).length} successful, ${results.filter(r => !r.success).length} failed`);
  return results;
}

// Save batch history
async function saveBatchHistory(batchResult) {
  try {
    const ref = admin.firestore().collection("BatchHistory").doc();

    const batchData = {
      batch_transfer_id: batchResult.batchId,
      cf_batch_transfer_id: batchResult.cfBatchId || null,
      status: batchResult.success ? "processing" : "failed",
      created_at: admin.firestore.FieldValue.serverTimestamp(),
      transfers_count: batchResult.data?.transfers?.length || 0,
      turf_ids: batchResult.data?.transfers?.map(t => t.turf_id) || [],
      ...(batchResult.success ? {
        message: "Batch created successfully",
        data: batchResult.data
      } : {
        error: batchResult.error,
        statusCode: batchResult.statusCode
      })
    };

    await ref.set(batchData);
    console.log(`💾 Saved batch history: ${ref.id}`);
    return ref.id;
  } catch (error) {
    console.error("❌ Error saving batch history:", error);
    return null;
  }
}

// Core payout logic
async function runPayouts() {
  try {
    // Step 1: Get transfers
    console.log("📥 Getting turf transfers...");
    const { transfers, processedTurfIds } = await getTurfTransfers();

    console.log(`📦 Total transfers fetched: ${transfers.length}`);

    if (transfers.length === 0) {
      console.warn("⚠️ No transfers available from Turfs");
      return {
        success: false,
        message: "No transfers available from Turfs - check if turfs have revenue and bank details",
        batches: [],
        totalTransfers: 0,
        totalBatches: 0
      };
    }

    // Step 2: Get token
    console.log("🔑 Getting Cashfree token...");
    const token = await getCashfreePayoutToken();
    if (!token) {
      throw new Error('Failed to retrieve Cashfree token');
    }

    console.log("✅ Token retrieved successfully");

    // Step 3: Create batch transfers
    console.log("🔄 Creating batch transfers...");
    const batchResults = await createBatchTransfers(token, transfers);

    // Step 4: Save results
    console.log("💾 Saving batch history...");
    const savedBatches = [];
    for (const batchResult of batchResults) {
      const docId = await saveBatchHistory(batchResult);
      savedBatches.push({
        batchId: batchResult.batchId,
        success: batchResult.success,
        documentId: docId,
        cfBatchId: batchResult.cfBatchId
      });
    }

    const successfulBatches = batchResults.filter(b => b.success).length;

    console.log("🏁 Payout process completed:", {
      totalTransfers: transfers.length,
      totalBatches: batchResults.length,
      successfulBatches: successfulBatches,
      failedBatches: batchResults.length - successfulBatches
    });

    // Step 5: Reset today_revenue if all batches successful
    if (successfulBatches === batchResults.length && processedTurfIds.length > 0) {
      console.log("🔄 Resetting today_revenue for processed turfs...");
      const batchUpdate = admin.firestore().batch();
      for (const turfId of processedTurfIds) {
        const ref = admin.firestore().collection("Turfs").doc(turfId);
        batchUpdate.update(ref, { today_revenue: 0 });
      }
      await batchUpdate.commit();
      console.log(`✅ Reset today_revenue for ${processedTurfIds.length} turfs`);
    } else {
      console.warn("⚠️ Not all batches successful or no processed turfs, skipping revenue reset");
    }

    return {
      success: true,
      message: `Processed ${transfers.length} transfers in ${batchResults.length} batches`,
      totalTransfers: transfers.length,
      totalBatches: batchResults.length,
      successfulBatches: successfulBatches,
      batches: savedBatches
    };
  } catch (error) {
    console.error("❌ Payout initiation failed:", {
      message: error.message,
      stack: error.stack
    });
    throw error;
  }
}

// HTTP Callable Function for initiating payouts
exports.initiatePayouts = functions.https.onCall(async (data, context) => {
  try {
    return await runPayouts();
  } catch (error) {
    throw new functions.https.HttpsError(
      'internal',
      error.message || 'Payout initiation failed'
    );
  }
});

// Scheduled Function for automatic payouts at 11 PM every day (Asia/Kolkata timezone)
exports.scheduledPayouts = onSchedule({
  schedule: '30 23 * * *',
  timeZone: 'Asia/Kolkata'
}, async (event) => {
  try {
    await runPayouts();
    console.log("✅ Scheduled payouts completed");
  } catch (error) {
    console.error("❌ Scheduled payouts failed:", error);
  }
});

// HTTP Callable Function for checking batch statuses
exports.checkBatchStatuses = onDocumentCreated('CashfreesStatusCheck/{docId}', async (snap, context) => {
  console.log("🚀 Triggered by new doc in CashfreesStatusCheck:", context.params.docId);

  const db = admin.firestore();
  const batchHistorySnapshot = await db.collection("BatchHistory").get();

  if (batchHistorySnapshot.empty) {
    console.log("⚠️ No batch history records found.");
    return null;
  }

  console.log(`📦 Found ${batchHistorySnapshot.size} BatchHistory documents`);

  // Get token for authorization
  const token = await getCashfreePayoutToken();
  if (!token) {
    console.error("❌ No token available, aborting update.");
    return null;
  }
  console.log("✅ Cashfree token retrieved");

  // Loop over all batches
  for (const doc of batchHistorySnapshot.docs) {
    const data = doc.data();
    const { batch_transfer_id, cf_batch_transfer_id, status } = data;

    console.log(
      `\n➡️ Checking Batch Doc: ${doc.id}`,
      `| batch_transfer_id: ${batch_transfer_id}`,
      `| cf_batch_transfer_id: ${cf_batch_transfer_id}`,
      `| current status: ${status}`
    );

    if (!cf_batch_transfer_id) {
      console.warn(`⚠️ Skipping ${doc.id} - missing cf_batch_transfer_id`);
      continue;
    }

    try {
      console.log(
        `🌐 Fetching status from Cashfree API for cf_batch_transfer_id: ${cf_batch_transfer_id}`
      );

      // Generate signature (required unless IP is whitelisted)
      const { signature, ts } = buildCfSignatureWithPublicKey(
        CF_CLIENT_ID,
        CF_PUBLIC_KEY_PEM
      );
      console.log(`🔑 Generated signature for batch status check: timestamp=${ts}`);

      // Fetch batch status from Cashfree using correct endpoint and query param
      const res = await axios.get(
        "https://api.cashfree.com/payout/transfers/batch",
        {
          headers: {
            "x-client-id": CF_CLIENT_ID,
            "x-client-secret": CF_CLIENT_SECRET,
            "Authorization": `Bearer ${token}`,
            "x-api-version": "2024-01-01",
            "x-cf-signature": signature,
            "x-cf-timestamp": ts,
          },
          params: {
            cf_batch_transfer_id: cf_batch_transfer_id,
          },
          timeout: 15000, // Increased timeout for safety
        }
      );

      console.log(
        `📨 Response from Cashfree for ${cf_batch_transfer_id}:`,
        JSON.stringify({
          status: res.data.status,
          message: res.data.message,
          transfers: res.data.transfers?.length
        }, null, 2)
      );

      const apiData = res.data || {};
      const newStatus = apiData.status || status;
      const newMessage = apiData.message || data.message;

      console.log("✅ Parsed API Data:", {
        batch_transfer_id: apiData.batch_transfer_id,
        cf_batch_transfer_id: apiData.cf_batch_transfer_id,
        status: newStatus,
        message: newMessage,
        transfers: apiData.transfers?.length || 0,
      });

      // Update Firestore with entire object
      await doc.ref.update({
        ...apiData,
        last_checked_at: admin.firestore.FieldValue.serverTimestamp(),
      });

      console.log(
        `✅ Updated Firestore Batch Doc ${doc.id} | batch_transfer_id: ${batch_transfer_id} | new status: ${newStatus}`
      );
    } catch (err) {
      console.error(
        `❌ Failed to update batch ${batch_transfer_id} (${doc.id}):`,
        {
          message: err.message,
          response: err.response?.data,
          status: err.response?.status
        }
      );
    }
  }

  console.log("🏁 Batch status check process completed");
  return null;
});



// Triggered when a document is deleted from Users/{uid}
exports.deleteAuthUser = onDocumentDeleted("Users/{uid}", async (event) => {
  const uid = event.params.uid;
  const deletedUser = event.data?.data();

  console.log(`🗑️ Firestore user deleted: UID = ${uid}`);

  try {
    // Try deleting using the UID (document ID)
    await getAuth().deleteUser(uid);
    console.log(`✅ Successfully deleted auth user UID: ${uid}`);
  } catch (error) {
    console.error(`❌ Error deleting auth user UID ${uid}:`, error);

    // Optional fallback: try deleting by email if UID deletion fails
    if (deletedUser && deletedUser.email) {
      try {
        const userRecord = await getAuth().getUserByEmail(deletedUser.email);
        await getAuth().deleteUser(userRecord.uid);
        console.log(`✅ Deleted auth user by email: ${deletedUser.email}`);
      } catch (err2) {
        console.error(`⚠️ Could not delete by email:`, err2);
      }
    }
  }
});






exports.sendBookingNotification = onDocumentUpdated(
  "Bookings-History/{bookingId}",
  async (event) => {
    console.log("🚀 Function triggered");

    try {
      const bookingId = event.params.bookingId;
      console.log("📌 Booking ID:", bookingId);

      const beforeData = event.data.before.data();
      const afterData = event.data.after.data();

      console.log("📥 Before Data:", beforeData);
      console.log("📤 After Data:", afterData);

      const beforeStatus = beforeData?.status;
      const afterStatus = afterData?.status;

      console.log("🔍 Status check");
      console.log("   Before:", beforeStatus);
      console.log("   After:", afterStatus);

      // 🔹 Allowed statuses
      const allowedStatuses = ["Cancelled", "Refunded"];

      // 🔹 Exit if status is not one we care about
      if (!allowedStatuses.includes(afterStatus)) {
        console.log("⛔ Status not handled. Exiting.");
        return;
      }

      // 🔹 Exit if status didn't actually change
      if (beforeStatus === afterStatus) {
        console.log("⛔ Status unchanged. Exiting.");
        return;
      }

      console.log("✅ Status transition detected:", afterStatus);

      // 🔹 Prevent duplicate notification per status
      const sentKey =
        afterStatus === "Cancelled"
          ? "cancelNotificationSent"
          : "refundNotificationSent";

      if (afterData[sentKey] === true) {
        console.log(`🔁 ${afterStatus} notification already sent. Exiting.`);
        return;
      }

      // 🔹 Get user email
      const userEmail = afterData.user_id;
      console.log("📧 User email:", userEmail);

      if (!userEmail) {
        console.log("❌ user_id missing. Exiting.");
        return;
      }

      // 🔹 Fetch user
      console.log("🔎 Fetching user from Users collection...");
      const userSnapshot = await admin
        .firestore()
        .collection("Users")
        .where("email", "==", userEmail)
        .limit(1)
        .get();

      console.log("📄 User query size:", userSnapshot.size);

      if (userSnapshot.empty) {
        console.log("❌ No user found. Exiting.");
        return;
      }

      const userData = userSnapshot.docs[0].data();
      console.log("👤 User data:", userData);

      const fcmToken = userData.fcm_token;
      console.log("📲 FCM token:", fcmToken);

      if (!fcmToken) {
        console.log("❌ FCM token missing. Exiting.");
        return;
      }

      // 🔹 Notification content based on status
      let notificationTitle = "";
      let notificationBody = "";

      if (afterStatus === "Cancelled") {
        notificationTitle = "Booking Cancelled ❌";
        notificationBody =
          "Your booking has been cancelled. Refund (if applicable) will be processed shortly.";
      }

      if (afterStatus === "Refunded") {
        notificationTitle = "Refund Processed 💸";
        notificationBody =
          `Your refund has been successfully processed.`;
      }

      const message = {
        token: fcmToken,
        notification: {
          title: notificationTitle,
          body: notificationBody,
        },
        data: {
          bookingId: bookingId,
          status: afterStatus,
          refundAmount: String(afterData.refund_amount || "0"),
        },
      };

      console.log("📨 Notification payload:", message);

      // 🔹 Send notification
      console.log("🚀 Sending notification...");
      const response = await admin.messaging().send(message);
      console.log("✅ Notification sent:", response);

      // 🔹 Mark notification as sent
      console.log(`📝 Marking ${sentKey} = true`);
      await event.data.after.ref.update({
        [sentKey]: true,
      });

      console.log("🎉 Function completed successfully");
    } catch (error) {
      console.error("🔥 Error in sendBookingNotification:", error);
    }
  }
);