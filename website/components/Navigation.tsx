"use client";

import { useState } from "react";
import { AnimatePresence, motion } from "framer-motion";
import { Logo } from "./Logo";

const links = [
  { label: "Platform", href: "#platform" },
  { label: "Roles", href: "#roles" },
  { label: "For PG Owners", href: "#owner-partnership" },
  { label: "How it works", href: "#how-it-works" },
  { label: "App", href: "#app" },
];

export function Navigation() {
  const [open, setOpen] = useState(false);

  return (
    <header className="fixed inset-x-0 top-0 z-50 px-4 pt-4 sm:px-6">
      <nav className="mx-auto flex max-w-6xl items-center justify-between rounded-2xl border border-white/60 bg-white/90 px-5 py-3 shadow-[0_10px_40px_rgba(12,27,52,0.08)] backdrop-blur-xl">
        <a href="#" aria-label="PGPulse home">
          <Logo />
        </a>

        <div className="hidden items-center gap-8 md:flex">
          {links.map((link) => (
            <a
              key={link.href}
              href={link.href}
              className="text-sm font-semibold text-[#526176] transition hover:text-[#ef3f43]"
            >
              {link.label}
            </a>
          ))}
          <a
            href="#download"
            className="rounded-full bg-[#ef3f43] px-5 py-2.5 text-sm font-bold text-white shadow-[0_8px_24px_rgba(239,63,67,0.28)] transition hover:-translate-y-0.5 hover:bg-[#dc3338]"
          >
            Download
          </a>
        </div>

        <button
          type="button"
          className="grid h-10 w-10 place-items-center rounded-full bg-[#0c1b34] text-white md:hidden"
          aria-label={open ? "Close menu" : "Open menu"}
          aria-expanded={open}
          onClick={() => setOpen((value) => !value)}
        >
          <span className="text-xl leading-none">{open ? "×" : "☰"}</span>
        </button>
      </nav>

      <AnimatePresence>
        {open && (
          <motion.div
            initial={{ opacity: 0, y: -8 }}
            animate={{ opacity: 1, y: 0 }}
            exit={{ opacity: 0, y: -8 }}
            className="mx-auto mt-2 max-w-6xl rounded-2xl border border-white/60 bg-white p-4 shadow-xl md:hidden"
          >
            {links.map((link) => (
              <a
                key={link.href}
                href={link.href}
                onClick={() => setOpen(false)}
                className="block rounded-xl px-4 py-3 font-semibold text-[#34445a] hover:bg-[#f7f7f7]"
              >
                {link.label}
              </a>
            ))}
            <a
              href="#download"
              onClick={() => setOpen(false)}
              className="mt-2 block rounded-xl bg-[#ef3f43] px-4 py-3 text-center font-bold text-white"
            >
              Download
            </a>
          </motion.div>
        )}
      </AnimatePresence>
    </header>
  );
}
