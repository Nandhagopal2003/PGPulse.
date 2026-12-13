"use client";

import Image from "next/image";
import { motion } from "framer-motion";
import { Navigation } from "@/components/Navigation";
import { Logo } from "@/components/Logo";

const audienceFeatures = [
  {
    label: "For tenants",
    title: "Find a place that feels right.",
    description:
      "Discover PGs, compare what matters and keep every detail in one calm, clear space.",
    accent: "#ef3f43",
    icon: "⌕",
  },
  {
    label: "For owners",
    title: "Run every property with clarity.",
    description:
      "Keep occupancy, resident details and daily operations organised from a single view.",
    accent: "#2f76d9",
    icon: "⌂",
  },
  {
    label: "For wardens",
    title: "Stay connected to every resident.",
    description:
      "Manage requests, records and communication without losing track of the day.",
    accent: "#20b6a5",
    icon: "✓",
  },
];

const reveal = {
  initial: { opacity: 0, y: 24 },
  whileInView: { opacity: 1, y: 0 },
  viewport: { once: true, amount: 0.2 },
  transition: { duration: 0.55 },
};

export default function Home() {
  return (
    <main className="overflow-hidden bg-[#fbfaf8] text-[#0c1b34]">
      <Navigation />

      <section className="relative min-h-[780px] overflow-hidden bg-[#0c1b34] pb-20 pt-36 sm:pt-40">
        <div className="hero-glow absolute -right-24 -top-24 h-[560px] w-[560px] rounded-full" />
        <div className="absolute left-[-15%] top-[40%] h-72 w-72 rounded-full bg-[#ef3f43]/10 blur-3xl" />
        <div className="relative mx-auto grid max-w-6xl items-center gap-14 px-6 lg:grid-cols-[1fr_0.9fr]">
          <motion.div
            initial={{ opacity: 0, y: 24 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ duration: 0.65 }}
          >
            <span className="inline-flex rounded-full border border-white/15 bg-white/8 px-4 py-2 text-xs font-bold uppercase tracking-[0.18em] text-[#7de5dc]">
              Built for modern PG living
            </span>
            <h1 className="mt-7 max-w-3xl text-5xl font-bold leading-[1.05] tracking-[-0.045em] text-white sm:text-6xl lg:text-7xl">
              One pulse for every{" "}
              <span className="text-[#ff6b6f]">PG experience.</span>
            </h1>
            <p className="mt-7 max-w-xl text-lg leading-8 text-[#bec8d8]">
              PGPulse makes PG discovery and management feel effortless—for
              tenants looking for home, owners growing their portfolio and
              wardens keeping everything moving.
            </p>
            <div className="mt-9 flex flex-col gap-3 sm:flex-row">
              <a
                href="#features"
                className="rounded-full bg-[#ef3f43] px-7 py-4 text-center font-bold text-white shadow-[0_12px_35px_rgba(239,63,67,0.32)] transition hover:-translate-y-1"
              >
                Explore PGPulse
              </a>
              <a
                href="#about"
                className="rounded-full border border-white/20 px-7 py-4 text-center font-bold text-white transition hover:bg-white/10"
              >
                Why PGPulse?
              </a>
            </div>
          </motion.div>

          <motion.div
            initial={{ opacity: 0, scale: 0.94, y: 30 }}
            animate={{ opacity: 1, scale: 1, y: 0 }}
            transition={{ duration: 0.75, delay: 0.12 }}
            className="relative"
          >
            <div className="absolute inset-8 rounded-[3rem] bg-[#ef3f43]/25 blur-3xl" />
            <div className="relative overflow-hidden rounded-[2.5rem] border border-white/15 bg-white/10 p-4 shadow-2xl backdrop-blur">
              <Image
                src="/images/tenant-discover.png"
                alt="A tenant discovering a PG with PGPulse"
                width={900}
                height={800}
                priority
                className="h-auto w-full rounded-[2rem]"
              />
            </div>
          </motion.div>
        </div>
      </section>

      <section id="about" className="py-24 sm:py-32">
        <motion.div
          {...reveal}
          className="mx-auto max-w-6xl px-6"
        >
          <div className="grid items-end gap-10 lg:grid-cols-[0.85fr_1.15fr]">
            <div>
              <p className="section-kicker">About PGPulse</p>
              <h2 className="mt-4 text-4xl font-bold tracking-tight sm:text-5xl">
                PG living, finally in sync.
              </h2>
            </div>
            <p className="text-lg leading-8 text-[#66758a]">
              PGPulse brings the people and details behind a PG together.
              Designed for Tamil Nadu, it replaces scattered conversations and
              paper-heavy routines with one dependable, easy-to-use experience.
            </p>
          </div>

          <div className="mt-16 grid gap-5 md:grid-cols-3">
            {[
              ["01", "Simple by design", "Clear journeys that feel natural from the very first tap."],
              ["02", "Made for real routines", "Built around the everyday needs of PG communities."],
              ["03", "One connected experience", "Tenants, owners and wardens move with the same rhythm."],
            ].map(([number, title, copy]) => (
              <div
                key={number}
                className="rounded-[2rem] border border-[#e9e5df] bg-white p-7 shadow-[0_12px_40px_rgba(12,27,52,0.04)]"
              >
                <span className="text-sm font-bold text-[#ef3f43]">{number}</span>
                <h3 className="mt-8 text-xl font-bold">{title}</h3>
                <p className="mt-3 leading-7 text-[#66758a]">{copy}</p>
              </div>
            ))}
          </div>
        </motion.div>
      </section>

      <section id="features" className="bg-[#f2efea] py-24 sm:py-32">
        <div className="mx-auto max-w-6xl px-6">
          <motion.div {...reveal} className="max-w-2xl">
            <p className="section-kicker">Built for everyone</p>
            <h2 className="mt-4 text-4xl font-bold tracking-tight sm:text-5xl">
              A better day for every role.
            </h2>
          </motion.div>

          <div className="mt-14 grid gap-6 lg:grid-cols-3">
            {audienceFeatures.map((feature, index) => (
              <motion.article
                key={feature.label}
                {...reveal}
                transition={{ duration: 0.55, delay: index * 0.08 }}
                className="group rounded-[2.25rem] bg-white p-8 shadow-[0_16px_50px_rgba(12,27,52,0.06)] transition hover:-translate-y-2"
              >
                <span
                  className="grid h-14 w-14 place-items-center rounded-2xl text-2xl font-bold text-white"
                  style={{ backgroundColor: feature.accent }}
                >
                  {feature.icon}
                </span>
                <p className="mt-10 text-xs font-bold uppercase tracking-[0.16em] text-[#8894a5]">
                  {feature.label}
                </p>
                <h3 className="mt-3 text-2xl font-bold leading-tight">
                  {feature.title}
                </h3>
                <p className="mt-4 leading-7 text-[#66758a]">
                  {feature.description}
                </p>
              </motion.article>
            ))}
          </div>
        </div>
      </section>

      <section id="app" className="py-24 sm:py-32">
        <div className="mx-auto grid max-w-6xl items-center gap-16 px-6 lg:grid-cols-2">
          <motion.div {...reveal} className="relative">
            <div className="absolute -inset-8 rounded-full bg-[#7de5dc]/20 blur-3xl" />
            <div className="relative overflow-hidden rounded-[2.5rem] bg-[#e9f8f5] p-5 sm:p-8">
              <Image
                src="/images/tenant-compare.png"
                alt="PGPulse mobile app comparison experience"
                width={900}
                height={760}
                className="h-auto w-full"
              />
            </div>
          </motion.div>

          <motion.div {...reveal}>
            <p className="section-kicker">The PGPulse app</p>
            <h2 className="mt-4 text-4xl font-bold tracking-tight sm:text-5xl">
              Everything you need, right in your pocket.
            </h2>
            <p className="mt-6 text-lg leading-8 text-[#66758a]">
              A focused mobile experience that keeps the important details
              close—wherever your day takes you.
            </p>
            <div className="mt-9 space-y-5">
              {[
                "Clear, guided experiences",
                "A familiar rhythm across every role",
                "Fast access to the details that matter",
              ].map((item) => (
                <div key={item} className="flex items-center gap-4">
                  <span className="grid h-8 w-8 place-items-center rounded-full bg-[#20b6a5] text-sm font-bold text-white">
                    ✓
                  </span>
                  <span className="font-semibold text-[#34445a]">{item}</span>
                </div>
              ))}
            </div>
          </motion.div>
        </div>
      </section>

      <section id="download" className="px-6 pb-24 sm:pb-32">
        <motion.div
          {...reveal}
          className="relative mx-auto max-w-6xl overflow-hidden rounded-[2.5rem] bg-[#ef3f43] px-6 py-16 text-center text-white sm:px-12 sm:py-20"
        >
          <div className="absolute -left-20 -top-20 h-72 w-72 rounded-full border-[48px] border-white/10" />
          <div className="absolute -bottom-24 -right-16 h-80 w-80 rounded-full border-[56px] border-white/10" />
          <div className="relative">
            <p className="text-xs font-bold uppercase tracking-[0.18em] text-white/75">
              Coming soon
            </p>
            <h2 className="mx-auto mt-5 max-w-3xl text-4xl font-bold tracking-tight sm:text-6xl">
              Your PG experience is about to get easier.
            </h2>
            <p className="mx-auto mt-6 max-w-xl text-lg leading-8 text-white/85">
              PGPulse for Android and iOS is on the way. We&apos;re putting the
              finishing touches on a smoother, smarter experience.
            </p>
            <div className="mt-10 flex flex-col justify-center gap-3 sm:flex-row">
              <div className="rounded-2xl bg-[#0c1b34] px-7 py-4 text-left">
                <span className="block text-[10px] uppercase tracking-widest text-white/60">
                  Android
                </span>
                <span className="font-bold">Coming soon</span>
              </div>
              <div className="rounded-2xl bg-[#0c1b34] px-7 py-4 text-left">
                <span className="block text-[10px] uppercase tracking-widest text-white/60">
                  iOS
                </span>
                <span className="font-bold">Coming soon</span>
              </div>
            </div>
          </div>
        </motion.div>
      </section>

      <footer className="bg-[#0c1b34] text-white">
        <div className="mx-auto max-w-6xl px-6 py-14">
          <div className="flex flex-col justify-between gap-10 md:flex-row">
            <div>
              <Logo inverse />
              <p className="mt-5 max-w-sm leading-7 text-[#aeb9ca]">
                A smarter, simpler PG experience for tenants, owners and wardens.
              </p>
            </div>
            <div className="grid grid-cols-2 gap-12 text-sm">
              <div>
                <p className="font-bold">Explore</p>
                <div className="mt-4 space-y-3 text-[#aeb9ca]">
                  <a className="block hover:text-white" href="#about">About</a>
                  <a className="block hover:text-white" href="#features">Features</a>
                  <a className="block hover:text-white" href="#app">App</a>
                </div>
              </div>
              <div>
                <p className="font-bold">PGPulse</p>
                <div className="mt-4 space-y-3 text-[#aeb9ca]">
                  <span className="block">For tenants</span>
                  <span className="block">For owners</span>
                  <span className="block">For wardens</span>
                </div>
              </div>
            </div>
          </div>
          <div className="mt-12 border-t border-white/10 pt-7 text-sm text-[#8492a7]">
            © {new Date().getFullYear()} PGPulse. Made for modern PG living.
          </div>
        </div>
      </footer>
    </main>
  );
}
