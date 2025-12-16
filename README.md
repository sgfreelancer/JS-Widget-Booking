```markdown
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
```