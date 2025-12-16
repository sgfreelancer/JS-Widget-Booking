#!/usr/bin/env bash
set -e
OUTDIR="hotel-booking-embed"
ZIPNAME="hotel-booking-embed.zip"
rm -rf "$OUTDIR" "$ZIPNAME"
mkdir -p "$OUTDIR"
# Write files (the script expects the file contents below to be pasted into the respective files)
cat > "$OUTDIR/iframe.html" <<'EOF'
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width,initial-scale=1" />
  <title>Iframe Booking Widget</title>
  <link rel="stylesheet" href="styles.css" />
</head>
<body>
  <main class="container">
    <h1>Iframe Booking Widget</h1>
    <div class="booking-widget">
      <iframe
        id="hotelBookingIframe"
        src="https://booking.example.com/widget?hotel_id=HOTEL123&lang=en&currency=USD"
        title="Hotel Booking"
        style="width:100%;height:720px;border:0;"
        sandbox="allow-scripts allow-same-origin allow-forms"
        loading="lazy"
        referrerpolicy="no-referrer"
      ></iframe>
    </div>

    <p id="status"></p>
  </main>

  <script>
    // Listen for postMessage events from the booking provider
    window.addEventListener('message', (ev) => {
      // Replace with the provider origin
      const ALLOWED_ORIGIN = 'https://booking.example.com';
      if (ev.origin !== ALLOWED_ORIGIN) return;
      const msg = ev.data;
      if (!msg || !msg.type) return;

      const statusEl = document.getElementById('status');

      if (msg.type === 'bookingSuccess') {
        statusEl.textContent = 'Booking successful — ID: ' + msg.bookingId;
        // Optionally redirect:
        // window.location.href = '/booking-confirmation?bid=' + encodeURIComponent(msg.bookingId);
      } else if (msg.type === 'bookingError') {
        statusEl.textContent = 'Booking failed: ' + (msg.error || 'Unknown error');
      } else {
        // handle other message types if defined by provider
        console.log('widget message', msg);
      }
    });
  </script>
</body>
</html>
EOF

cat > "$OUTDIR/widget.html" <<'EOF'
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width,initial-scale=1" />
  <title>JS Widget Booking</title>
  <link rel="stylesheet" href="styles.css" />
</head>
<body>
  <main class="container">
    <h1>JS Booking Widget</h1>

    <div id="hotel-booking-root"></div>

    <!-- Replace with the provider's widget loader URL -->
    <script src="https://booking.example.com/widget-loader.js" defer></script>

    <script>
      document.addEventListener('DOMContentLoaded', () => {
        if (!window.BookingWidget) {
          // If the provider script is not available locally, this will fail.
          // The real provider exposes a BookingWidget API.
          console.error('BookingWidget library not found. Replace the src with the provider script URL.');
          // For demo, we can mount a placeholder:
          const root = document.getElementById('hotel-booking-root');
          root.innerHTML = '<p style="color:#666">Booking widget would load here (provider script missing).</p>';
          return;
        }

        BookingWidget.init({
          container: '#hotel-booking-root',
          hotelId: 'HOTEL123',
          apiKey: 'PUBLIC_API_KEY_GOES_HERE', // public only
          locale: 'en',
          currency: 'USD',
          defaultDates: { checkin: '2026-01-10', checkout: '2026-01-12' },
          defaultGuests: 2,
          styles: {
            primaryColor: '#1976d2',
            fontFamily: 'Inter, system-ui, sans-serif'
          },
          onBookingSuccess: (booking) => {
            console.log('booking success', booking);
            // Redirect to confirmation page
            window.location.href = '/booking-confirmation?bid=' + encodeURIComponent(booking.id);
          },
          onError: (err) => {
            console.error('booking error', err);
            alert('We could not complete the booking. Please try again.');
          }
        });
      });
    </script>
  </main>
</body>
</html>
EOF

cat > "$OUTDIR/inline_form.html" <<'EOF'
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width,initial-scale=1" />
  <title>Inline Booking Form</title>
  <link rel="stylesheet" href="styles.css" />
</head>
<body>
  <main class="container">
    <h1>Inline Booking Form</h1>

    <form id="quick-book" class="form">
      <label>
        Check-in
        <input type="date" id="checkin" name="checkin" required />
      </label>
      <label>
        Check-out
        <input type="date" id="checkout" name="checkout" required />
      </label>
      <label>
        Guests
        <input type="number" id="guests" name="guests" value="2" min="1" required />
      </label>
      <label>
        Name
        <input type="text" id="guestName" name="guestName" required />
      </label>
      <label>
        Email
        <input type="email" id="guestEmail" name="guestEmail" required />
      </label>
      <button type="submit">Book Now</button>
    </form>

    <div id="result" aria-live="polite"></div>
  </main>

  <script>
    document.getElementById('quick-book').addEventListener('submit', async (e) => {
      e.preventDefault();
      const payload = {
        hotelId: 'HOTEL123',
        checkin: document.getElementById('checkin').value,
        checkout: document.getElementById('checkout').value,
        guests: parseInt(document.getElementById('guests').value, 10),
        guestName: document.getElementById('guestName').value,
        guestEmail: document.getElementById('guestEmail').value
      };

      const resultEl = document.getElementById('result');
      resultEl.textContent = 'Submitting...';

      try {
        const resp = await fetch('/api/create-booking', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify(payload)
        });
        if (!resp.ok) throw new Error('Booking failed: ' + resp.status);
        const result = await resp.json();
        if (result.redirectToPayment) {
          window.location.href = result.redirectToPayment;
        } else {
          resultEl.textContent = 'Booking confirmed: ' + result.bookingId;
        }
      } catch (err) {
        console.error(err);
        resultEl.textContent = 'Unable to complete booking. Please try again later.';
      }
    });
  </script>
</body>
</html>
EOF

cat > "$OUTDIR/server.js" <<'EOF'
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
EOF

cat > "$OUTDIR/styles.css" <<'EOF'
:root {
  --max-width: 980px;
  --accent: #1976d2;
}
body { font-family: Inter, system-ui, -apple-system, 'Segoe UI', Roboto, sans-serif; margin:0; padding:20px; background:#f7f9fb; color:#111; }
.container { max-width:var(--max-width); margin:0 auto; background:white; padding:20px; border-radius:8px; box-shadow:0 6px 18px rgba(0,0,0,0.06); }
.booking-widget { position: relative; padding-top: 56.25%; overflow:hidden; border-radius:6px; }
.booking-widget iframe { position:absolute; top:0; left:0; width:100%; height:100%; border:0; }
.form { display:grid; gap:8px; max-width:520px; }
.form label { display:flex; flex-direction:column; font-size:0.95rem; }
.form input, .form button { padding:8px 10px; font-size:1rem; border:1px solid #ddd; border-radius:6px; }
.form button { background:var(--accent); color:#fff; border:0; cursor:pointer; }
#result { margin-top:12px; color:#333; }
EOF

cat > "$OUTDIR/README.md" <<'EOF'
````markdown
name=README.md
# Hotel Booking Embed Examples

This archive contains three client-side examples and a small sample server:

Files:
- iframe.html — iframe widget example with postMessage handling.
- widget.html — JavaScript widget example (requires provider script).
- inline_form.html — inline form that posts to `/api/create-booking`.
- server.js — example Node/Express handler (for local testing).
- styles.css — shared styling.
- create_zip.sh — script to write files and package them into a zip.

How to run locally:
1. Ensure Node.js is installed.
2. Install dependencies (if testing server):
   - npm init -y
   - npm install express body-parser node-fetch@2
3. Start the example server:
   - node server.js
4. Open `http://localhost:3000/inline_form.html` (or the other html files).

How to create the zip (if you didn't run the provided script):
- From a Unix-like shell:
  mkdir hotel-booking-embed
  # copy files into that folder
  cd hotel-booking-embed
  zip -r ../hotel-booking-embed.zip .
  cd ..

Notes:
- Replace provider endpoints, API keys, and origins with your real booking provider values.
- Never embed secret API keys in client-side code. Use a server for actions requiring secrets.
- Use HTTPS in production and follow PCI rules for payments.