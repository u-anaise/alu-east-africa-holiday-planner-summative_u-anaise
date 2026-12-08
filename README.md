# East Africa Holiday Planner

A web app that shows the public holidays of the eight East African Community countries, so students and travellers can plan assignments, trips and long weekends.

- **Live site:** https://www.webserverana.tech/holiday/
- **Demo video:** https://youtu.be/_eJubn2g0Ts
- **Repository:** https://github.com/u-anaise/alu-east-africa-holiday-planner-summative_u-anaise

## What it does

- Choose a country (Rwanda, Kenya, Uganda, Tanzania, Burundi, South Sudan, DR Congo, Somalia) and a year, and see that country's public holidays.
- Search holidays by name, filter them by month, and sort them by date (earliest or latest) or by name (A to Z).
- Each holiday shows its weekday, its type and how many days are left. Holidays on a Monday or Friday get a "Long weekend" tag.
- Compare two countries side by side. The table matches holidays by date and shows which dates are shared and which belong to only one country.
- Clear error messages for a bad year, a rejected API key, no internet connection, a reached request limit, a server problem or unexpected data.

## CodeVibe Extension
At first, the extension was working so well until I mistakenly ctrl-Xed the whole content of style.css and got flagged when I added it back. Since then, my authorship percentage kept going up day by day and the ownership didn't move up. I've also spent a long time trying to correct that with no positive results, but decided to upload the report file eitherway because I have to. I hope you take that into consideration.

## Technologies

HTML, CSS and JavaScript (no frameworks), the Calendarific API, Nginx and HAProxy for deployment, Docker and GitHub Actions for the bonus tasks.

## API used

**Calendarific** provides public holiday data for most countries.

- Website: https://calendarific.com
- Documentation: https://calendarific.com/api-documentation
- Request used: `GET https://calendarific.com/api/v2/holidays?api_key=KEY&country=RW&year=2026`
- The app reads each holiday's name, date and type. The free plan allows 500 requests per month.

The API key is not stored in this repository. It is kept in `config.js`, which is listed in `.gitignore`. The key is provided in the submission comment.

## Run it locally

1. Clone the repository:
   ```
   git clone https://github.com/u-anaise/alu-east-africa-holiday-planner-summative_u-anaise.git
   cd alu-east-africa-holiday-planner-summative_u-anaise
   ```
2. Create your key file from the example (PowerShell):
   ```
   Copy-Item config.example.js config.js
   ```
   Open `config.js` and replace the placeholder with the API key from the submission comment.
3. Open `index.html` in your browser. No build step or server is needed.

### Run it with Docker (optional)

```
docker compose up --build
```
Then open http://localhost:8090. Stop it with Ctrl+C and run `docker compose down`. If port 8090 is busy on your computer, change the first number in the `ports` line of `docker-compose.yml`. `config.js` must exist before you start, because Docker mounts it into the container and the key is never copied into the image.

## Deployment on Web01 and Web02

Both web servers run Nginx. My earlier web infrastructure work already used `/var/www/html` for another site, so I put this app in its own folder and left the old site untouched. On each server I did the following:

1. Connected over SSH and cloned the repository into `/var/www`:
   ```
   cd /var/www
   git clone https://github.com/u-anaise/alu-east-africa-holiday-planner-summative_u-anaise.git
   ```
2. Created `config.js` by hand inside the app folder with my API key (this file is not in GitHub).
3. Made a backup of the Nginx site file, then added this block inside the `server { }` section, above `location / {`. On Web02 the header says `web02`:
   ```
   location /holiday {
       alias /var/www/alu-east-africa-holiday-planner-summative_u-anaise;
       index index.html;
       add_header X-Served-By web01;
   }
   ```
4. Checked the configuration and reloaded Nginx:
   ```
   sudo nginx -t
   sudo systemctl reload nginx
   ```
5. Tested each server directly with `curl -sI http://localhost/holiday/` and checked that `style` and `script` files return 200.

The `X-Served-By` header only exists so I can see which server answered a request.

### Why a path and not a subdomain

I first tried a subdomain (`holiday.webserverana.tech`), but the HTTPS certificate on the load balancer only covers `www.webserverana.tech`, so browsers would show a certificate warning. Serving the app at `/holiday/` on the existing domain uses the certificate that already works and does not change the load balancer.

### Updating the servers

After pushing new code, on each server:
```
cd /var/www/alu-east-africa-holiday-planner-summative_u-anaise
git pull
```
`config.js` is not affected because Git ignores it.

## Load balancer (Lb01)

Lb01 runs HAProxy. It was configured earlier in my web infrastructure work and I reused it for this project. It redirects HTTP to HTTPS, handles the certificate, and shares requests between the two web servers using round robin. The `check` option makes HAProxy test whether each server is alive. (Server addresses are replaced with placeholders here.)

```
frontend http-in
    bind *:80
    mode http
    http-request redirect scheme https code 301 unless { ssl_fc }

frontend https-in
    bind *:443 ssl crt /etc/haproxy/certs/www.webserverana.tech.pem
    mode http
    default_backend web-backend

backend web-backend
    mode http
    balance roundrobin
    server 7415-web-01 WEB01_IP:80 check
    server 7415-web-02 WEB02_IP:80 check
```

No change was needed on Lb01 for this app. HAProxy passes each request to either Web01 or Web02, and both serve `/holiday/` from the same code.

### How I tested the load balancer

Requesting the live address several times and printing the `X-Served-By` header:
```
for i in 1 2 3 4 5 6; do curl -sI https://www.webserverana.tech/holiday/ | grep -i -E "^HTTP|x-served-by"; done
```
Result: every response was `200 OK` and the header alternated between `web02` and `web01`.

To check that both servers hold the same code, I downloaded `script.js` six times through the load balancer and compared the checksums:
```
for i in 1 2 3 4 5 6; do curl -s https://www.webserverana.tech/holiday/script.js | md5sum; done
```
All six checksums were identical.

## Bonus tasks

- **Caching:** holiday lists are saved in the browser (`localStorage`) per country and year, so repeated searches use no API requests. This protects the 500 requests per month limit.
- **Input validation and safe output:** the year must be a whole number between 2000 and 2100, and the countries come from a fixed list. All text from the API is placed on the page with `textContent` and never as HTML, so API data cannot run as code. There is no database, so SQL injection does not apply.
- **Docker:** a `Dockerfile` (Nginx image) and `docker-compose.yml` run the app in a container for local use. The servers run Nginx directly and do not use Docker.
- **CI:** a GitHub Actions workflow (`.github/workflows/ci.yml`) runs on every push. It checks that `config.js` is not committed, that the main files exist, that `script.js` has no syntax errors, and that the Docker image builds. Deployment to the servers is still manual with `git pull`, so I have not set up automatic deployment (CD).

## Challenges and how I solved them

- **RapidAPI sign-up:** I could not create a RapidAPI account, so I switched to Calendarific, which gives a free key directly on its own site.
- **Limited requests:** the free plan allows only 500 requests a month, so I added caching.
- **Keeping the key out of GitHub:** I put the key in `config.js`, added it to `.gitignore`, and created the file by hand on each server. `config.example.js` shows the format.
- **Certificate for a subdomain:** the load balancer certificate did not cover my subdomain, so I used a `/holiday/` path on the existing domain.
- **Compare feature bugs:** while testing the compare table I found typos (a wrong variable name and wrong conditions) that crashed it for some country pairs, and fixed them.
- **Docker port conflict:** ports 8080 and 8081 were already used by other containers on my laptop, so I used port 8090.

## Limitations

- The API key is in `config.js`, which is downloadable from the live site, because this is a browser-only app. The key is kept out of GitHub, but it cannot be fully hidden from someone using the live site.
- Saved results do not expire. Clear the browser's site data to fetch fresh holidays.
- The data comes from Calendarific as is, so some entries marked "Provisional", or seasons such as solstices, appear in the lists.
- Compare matches holidays by date, so names of the same event can differ between two countries.

## Credits

- Holiday data: [Calendarific](https://calendarific.com)
- Colour palette: "peoples holiday 2" by Ashley Wood, from Adobe Color
- Nginx, HAProxy, Docker and GitHub Actions