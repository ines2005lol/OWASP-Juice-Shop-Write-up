# Tools & useful websites

The tools and sites I used across these challenges, with a short note on what
each one is for and where it came in handy.

## Core

- **[Browser DevTools](https://developer.chrome.com/docs/devtools/)** (`F12`) —
  Built into the browser. The Elements, Sources, Network, Console and
  Application/Storage tabs let me read the page's code, edit HTML live, watch
  requests, and inspect cookies. Used in almost every challenge.
- **[Docker](https://www.docker.com/)** — Runs OWASP Juice Shop in a container
  with one command, no Node setup needed. See [SETUP.md](SETUP.md).
- **[OWASP Juice Shop companion guide](https://pwning.owasp-juice.shop/)** — The
  official guide to the app and its challenges. Documents features and hints
  (e.g. the Shift-click notification trick in Mass Dispel).

## Encoding & crypto

- **[urlencoder.org](https://www.urlencoder.org/)** — Encodes/decodes URLs.
  Turned payloads and file names into URL-safe form (DOM XSS, Missing Encoding).
- **[CyberChef](https://gchq.github.io/CyberChef/)** — Swiss-army knife for
  Base64, hex, hashes, JWTs and more; good for decoding anything by hand.
- **[jwt.io](https://www.jwt.io/)** — Decodes and inspects JSON Web Tokens.
  Used to read the login token's payload and spot the stored password hash
  (Weird Crypto).
- **[hashes.com hash identifier](https://hashes.com/en/tools/hash_identifier)** —
  Identifies a hash's algorithm and tries to crack common ones. Confirmed the
  admin password was unsalted MD5 (Weird Crypto).

## Intercepting & testing

- **[Burp Suite Community](https://portswigger.net/burp/communitydownload)** —
  Proxy that intercepts and lets me modify requests between the browser and the
  server; useful when a change can't be made in the page itself.

## Reference

- **[OWASP Top 10](https://owasp.org/www-project-top-ten/)** — The standard list
  of web security risks; I map each challenge to its category.
- **[PayloadsAllTheThings](https://github.com/swisskyrepo/PayloadsAllTheThings)** —
  A big collection of attack payloads and techniques, handy when a challenge
  needs a specific injection string.
