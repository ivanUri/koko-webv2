import type { Metadata } from "next";
import { blogPosts, getPostBySlug, getRelatedPosts } from "@/lib/blog-posts";
import { getCategoryForPost } from "@/lib/blog-categories";
import { BlogDetailView } from "@/components/blog/blog-detail-view";
import { JsonLdScript } from "@/components/seo/json-ld";
import { articleJsonLd, breadcrumbJsonLd, createMetadata } from "@/lib/seo";
import { notFound } from "next/navigation";

export const dynamicParams = false;

export function generateStaticParams() {
  return blogPosts.map((post) => ({ slug: post.slug }));
}

export async function generateMetadata({
  params,
}: {
  params: Promise<{ slug: string }>;
}): Promise<Metadata> {
  const { slug } = await params;
  const post = getPostBySlug(slug);

  if (!post) {
    return createMetadata({
      title: "Story not found",
      description: "No published Koko engineering story for this URL.",
      path: `/blog/${slug}`,
      noIndex: true,
    });
  }

  const category = getCategoryForPost(post);

  return createMetadata({
    title: post.title,
    description: post.excerpt,
    path: `/blog/${post.slug}`,
    type: "article",
    publishedTime: post.publishedAt,
    modifiedTime: post.publishedAt,
    authors: [post.author],
    section: category.name,
    keywords: [post.category, "Koko engineering", "browser runtime", category.name],
  });
}

export default async function BlogDetailPage({
  params,
}: {
  params: Promise<{ slug: string }>;
}) {
  const { slug } = await params;
  const post = getPostBySlug(slug);

  if (!post) notFound();

  const relatedPosts = getRelatedPosts(post);
  const category = getCategoryForPost(post);

  return (
    <>
      <JsonLdScript
        data={[
          articleJsonLd({
            title: post.title,
            description: post.excerpt,
            path: `/blog/${post.slug}`,
            publishedAt: post.publishedAt,
            author: post.author,
          }),
          breadcrumbJsonLd([
            { name: "Home", path: "/" },
            { name: "Blog", path: "/blog" },
            { name: category.name, path: `/blog/category/${category.slug}` },
            { name: post.title, path: `/blog/${post.slug}` },
          ]),
        ]}
      />
      <BlogDetailView post={post} relatedPosts={relatedPosts} />
    </>
  );
}