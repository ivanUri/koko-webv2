# V1 route and style migration reference

The V1 working source snapshot was reconstructed through GitHub: all 167
file modes/blob SHA values matched the source tree. Git history was not
available via the authenticated connector. The files under v1-router are
byte-for-byte copies of the original app route/layout/metadata source.
The two original CSS files are unchanged under frontend/styles/legacy.

They are reference files, not part of the Zig build or a Next.js runtime.
Native route handlers and HTML fragments serve the old URLs (including
26 documentation pages, six current evergreen blog posts and nine categories).
Content snapshots are from V1, not new verification. Imported HTML has an
allowlist of tags and safe href schemes. V1 publication manifest limits blog
migration to articles marked as published. Original internal relative
article links require a separate link audit before production cutover.
