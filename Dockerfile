# Official Postiz image (nginx :5000 in front of frontend :4200, backend :3000
# and the Temporal worker), with two Railway fixes. Bump the tag to upgrade.
FROM ghcr.io/gitroomhq/postiz-app:v2.26.3

# Until upstream fixes it: Meta answers 1772107 ("Instagram Comment Not Added")
# to first comments it did publish, and Postiz marks the live post ERROR. The
# patched provider (Victor1Ja/postiz-app, branch ladrilloyley/v2.26.3, commit
# 6d7c74f) looks for the comment before failing. The checksum is v2.26.3's own
# file: after a tag bump the build stops here until the patch is redone on top.
COPY patches/instagram.provider.ts /tmp/instagram.provider.ts
RUN cd /app/libraries/nestjs-libraries/src/integrations/social \
 && echo "e4544da6e319a49df43f70138d0f76435afae87e86cbbdcd74fe7ed1580b7290  instagram.provider.ts" | sha256sum -c - \
 && mv /tmp/instagram.provider.ts instagram.provider.ts \
 && cd /app && NODE_OPTIONS="--max-old-space-size=4096" pnpm run build:orchestrator \
 && grep -q findOwnComment apps/orchestrator/dist/libraries/nestjs-libraries/src/integrations/social/instagram.provider.js

# Postiz sets its auth cookie on the registrable domain of FRONTEND_URL. On a
# *.up.railway.app address that is ".railway.app", so the session would be sent
# to every site hosted on Railway. Rewrite it to the exact host.
RUN sed -i 's|^\(\s*\)server_name _;|&\n\1proxy_cookie_domain ~. $host;|' /etc/nginx/nginx.conf \
 && grep -q proxy_cookie_domain /etc/nginx/nginx.conf && nginx -t

# Constants from upstream's docker-compose. Media lives on the /uploads volume and
# nginx serves it from the same domain, so social networks can fetch it.
ENV IS_GENERAL=true \
    BACKEND_INTERNAL_URL=http://localhost:3000 \
    STORAGE_PROVIDER=local \
    UPLOAD_DIRECTORY=/uploads \
    NEXT_PUBLIC_UPLOAD_DIRECTORY=/uploads

# Starts nginx and Postiz, or a page explaining the memory floor on plans below it (Trial and
# Free), where Postiz's processes would be killed in a loop and the deploy would fail.
COPY --chmod=0755 railway-entrypoint.sh /usr/local/bin/railway-entrypoint.sh
COPY --chmod=0644 railway-notice.mjs /opt/railway-notice.mjs
CMD ["/usr/local/bin/railway-entrypoint.sh"]
