import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "PGPulse — The smarter way to manage your PG",
  description:
    "PGPulse brings tenants, owners and wardens together with a simpler, smarter PG management experience.",
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en">
      <body>{children}</body>
    </html>
  );
}
