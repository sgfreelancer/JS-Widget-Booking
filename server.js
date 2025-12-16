/*
Basic Node/Express example server for handling booking requests.
This forwards booking data to a hypothetical provider and returns the provider response.
Do NOT use in production without input validation, error handling, rate limiting,
HTTPS, secrets stored in environment variables, and payment security.
*/
const express = require('express');
const fetch = require('node-fetch'); // npm i node-fetch@2 or use global fetch in newer Node
const bodyParser = require('body-parser');

const app = express();
const PORT = process.env.PORT || 3000;

app.use(bodyParser.json());
app.use(express.static('.')); // serve the static example files

app.post('/api/create-booking', async (req, res) => {
  try {
    const { hotelId, checkin, checkout, guests, guestName, guestEmail } = req.body;
    // Basic validation (extend for production)
    if (!hotelId || !checkin || !checkout || !guestName || !guestEmail) {
      return res.status(400).json({ error: 'Missing required fields' });
    }

    // Call provider API (replace URL and payload with real provider API)
    const providerResp = await fetch('https://api.bookingprovider.com/bookings', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ' + (process.env.BOOKING_API_SECRET || 'REPLACE_WITH_SECRET')
      },
      body: JSON.stringify({
        hotelId, checkin, checkout, guests, guestName, guestEmail
      })
    });

    const body = await providerResp.json().catch(() => ({}));

    if (!providerResp.ok) {
      return res.status(502).json({ error: 'Provider error', details: body });
    }

    // Example response: { id, paymentUrl }
    res.json({
      success: true,
      bookingId: body.id || 'demo-12345',
      redirectToPayment: body.paymentUrl || null
    });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

app.listen(PORT, () => {
  console.log(`Example server running at http://localhost:${PORT}`);
});