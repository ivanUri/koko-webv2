import { blogPosts } from "@/lib/blog-posts";
import { absoluteUrl } from "@/lib/seo";
import { SITE } from "@/lib/site";

export const dynamic = "force-static";

function xml(value: string) {
  return value.replace(/[&<>"']/g, char => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&apos;" }[char] ?? char));
}

export function GET() {
  const items = [...blogPosts].sort((a,b) => Date.parse(b.publishedAt)-Date.parse(a.publishedAt)).map(post => {
    const url = absoluteUrl("/blog/" + post.slug);
    const date = new Date(post.publishedAt);
    return "<item><title>" + xml(post.title) + "</title><link>" + xml(url) + "</link><guid isPermaLink=\"true\">" + xml(url) + "</guid><description>" + xml(post.excerpt) + "</description>" + (Number.isFinite(date.getTime()) ? "<pubDate>" + date.toUTCString() + "</pubDate>" : "") + "</item>";
  }).join("");
  return new Response('<?xml version="1.0" encoding="UTF-8"?><rss version="2.0" xmlns:atom="http://www.w3.org/2005/Atom"><channel><title>Koko Engineering Notes</title><link>' + absoluteUrl("/blog") + '</link><description>' + xml(SITE.description) + '</description><language>en</language><atom:link href="' + absoluteUrl("/feed.xml") + '" rel="self" type="application/rss+xml"/>' + items + '</channel></rss>', { headers: { "Content-Type": "application/rss+xml; charset=utf-8" } });
}
