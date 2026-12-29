# Include inside the existing makindyesmc.go.ug HTTPS server block only.
# Keep the dashboard, pooler and management routes private.
location ^~ /auth/v1/ {
    proxy_pass http://127.0.0.1:18000/auth/v1/;
    include /opt/msmc-supabase/proxy-headers.inc;
}
location ^~ /rest/v1/ {
    proxy_pass http://127.0.0.1:18000/rest/v1/;
    include /opt/msmc-supabase/proxy-headers.inc;
}
location ^~ /storage/v1/ {
    client_max_body_size 26m;
    proxy_pass http://127.0.0.1:18000/storage/v1/;
    include /opt/msmc-supabase/proxy-headers.inc;
    add_header Content-Security-Policy "sandbox; default-src 'none'" always;
    add_header X-Content-Type-Options nosniff always;
}
location = /functions/v1/mr-ssabagabo {
    proxy_pass http://127.0.0.1:18000/functions/v1/mr-ssabagabo;
    include /opt/msmc-supabase/proxy-headers.inc;
}
