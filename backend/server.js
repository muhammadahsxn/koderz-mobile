/**
 * Starts Koderz (Node.js + Express).
 *
 * Start with:  npm run dev   (restarts when a backend file changes)
 *        or:   npm start
 *
 * This copy has no web pages. Check that it runs at
 * http://localhost:5000/api/health .
 */
require("dotenv").config(); // first, because the other files read the settings

const app = require("./app");

const PORT = process.env.PORT || 5000;

app.listen(PORT, () => {
    console.log(`Koderz running at http://localhost:${PORT}`);
});
