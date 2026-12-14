"use client";

import Image from "next/image";
import {
  motion,
  useMotionValue,
  useReducedMotion,
  useSpring,
} from "framer-motion";
import { Navigation } from "@/components/Navigation";
import { Logo } from "@/components/Logo";

const ownerEnquiryUrl =
  "https://docs.google.com/forms/d/e/1FAIpQLSc_AaXpCL8520LOK--08L1Jj8iqfv5LYpim6vM1GBlphstC8Q/viewform";

const reveal = {
  initial: { opacity: 0, y: 28 },
  whileInView: { opacity: 1, y: 0 },
  viewport: { once: true, amount: 0.18 },
  transition: { duration: 0.65, ease: "easeOut" as const },
};

const roleSections = [
  {
    kicker: "TENANTS",
    title: "Find your place. Keep your stay in sync.",
    copy:
      "Explore PG accommodation, understand stay details and raise complaints without chasing updates across different chats.",
    points: [
      "Discover PG accommodation",
      "View stay information",
      "Raise complaints",
      "Manage stay-related activities",
    ],
    image: "/images/tenant-discover.png",
    alt: "Tenant discovering a PG with PGPulse",
    tone: "tenant",
  },
  {
    kicker: "OWNERS",
    title: "A clear view of every PG operation.",
    copy:
      "Keep property, tenant and complaint information organised so daily decisions stay informed and every building remains visible.",
    points: [
      "Manage PG properties",
      "Organise tenant information",
      "Monitor operations",
      "Manage complaints",
    ],
    image: "/images/tenant-connect.png",
    alt: "PGPulse accommodation connection preview",
    tone: "owner",
  },
  {
    kicker: "WARDENS",
    title: "Support the people inside your assigned PG.",
    copy:
      "Stay focused on assigned responsibilities with a practical view of tenant requests, complaints and daily PG operations.",
    points: [
      "Handle assigned responsibilities",
      "Manage complaints",
      "Support daily operations",
      "Keep tenant communication clear",
    ],
    image: "/images/tenant-compare.png",
    alt: "PGPulse accommodation comparison preview",
    tone: "warden",
  },
] as const;

const processSteps = [
  {
    number: "01",
    title: "Discover",
    copy: "Tenants find accommodation and understand the details that matter.",
  },
  {
    number: "02",
    title: "Connect",
    copy: "Owners and wardens keep property, tenant and daily information aligned.",
  },
  {
    number: "03",
    title: "Organise",
    copy: "Stay information, requests and complaints move through one clear experience.",
  },
];

function CheckIcon() {
  return (
    <svg viewBox="0 0 24 24" aria-hidden="true">
      <path d="M5 12.5 9.2 17 19 7" />
    </svg>
  );
}

function ArrowIcon() {
  return (
    <svg viewBox="0 0 24 24" aria-hidden="true">
      <path d="M5 12h14M13 6l6 6-6 6" />
    </svg>
  );
}

function BuildingVisual() {
  const reducedMotion = useReducedMotion();
  const rotateX = useMotionValue(0);
  const rotateY = useMotionValue(0);
  const smoothX = useSpring(rotateX, { stiffness: 120, damping: 18 });
  const smoothY = useSpring(rotateY, { stiffness: 120, damping: 18 });

  function handlePointerMove(event: React.PointerEvent<HTMLDivElement>) {
    if (reducedMotion) return;
    const rect = event.currentTarget.getBoundingClientRect();
    const x = (event.clientX - rect.left) / rect.width - 0.5;
    const y = (event.clientY - rect.top) / rect.height - 0.5;
    rotateY.set(x * 9);
    rotateX.set(y * -7);
  }

  function resetPointer() {
    rotateX.set(0);
    rotateY.set(0);
  }

  return (
    <div
      className="building-stage"
      onPointerMove={handlePointerMove}
      onPointerLeave={resetPointer}
    >
      <div className="building-aura" />
      <motion.div
        className="building-perspective"
        style={{ rotateX: smoothX, rotateY: smoothY }}
        animate={reducedMotion ? undefined : { y: [0, -10, 0] }}
        transition={
          reducedMotion
            ? undefined
            : { duration: 5.5, repeat: Infinity, ease: "easeInOut" }
        }
      >
        <div className="building-shadow" />
        <div className="building-shell">
          <div className="building-roof">
            <span />
            <span />
          </div>
          {[0, 1, 2, 3].map((floor) => (
            <div className="building-floor" key={floor}>
              {[0, 1, 2].map((window) => (
                <span
                  className={`building-window ${window === 1 ? "window-lit" : ""}`}
                  key={window}
                >
                  <i />
                </span>
              ))}
              <div className="building-balcony" />
            </div>
          ))}
          <div className="building-entry">
            <span />
            <i />
          </div>
        </div>
      </motion.div>

      <motion.div
        className="float-card float-card-top"
        animate={reducedMotion ? undefined : { y: [0, -8, 0] }}
        transition={
          reducedMotion
            ? undefined
            : { duration: 4.2, repeat: Infinity, ease: "easeInOut" }
        }
      >
        <span className="float-icon">✓</span>
        <span>
          <b>Room available</b>
          <small>2 rooms · 3 beds</small>
        </span>
      </motion.div>

      <motion.div
        className="float-card float-card-bottom"
        animate={reducedMotion ? undefined : { y: [0, 7, 0] }}
        transition={
          reducedMotion
            ? undefined
            : { duration: 4.8, repeat: Infinity, ease: "easeInOut" }
        }
      >
        <span className="float-icon float-icon-teal">↗</span>
        <span>
          <b>Operations in sync</b>
          <small>Tenants · Owners · Wardens</small>
        </span>
      </motion.div>
    </div>
  );
}

function PhoneMockup({
  src,
  alt,
  className = "",
}: {
  src: string;
  alt: string;
  className?: string;
}) {
  return (
    <div className={`phone-mockup ${className}`}>
      <div className="phone-speaker" />
      <div className="phone-screen">
        <Image src={src} alt={alt} width={900} height={760} />
      </div>
    </div>
  );
}

export default function Home() {
  return (
    <main className="site-shell">
      <Navigation />

      <section className="hero-section" id="top">
        <div className="hero-grid" />
        <div className="hero-orb hero-orb-one" />
        <div className="hero-orb hero-orb-two" />
        <div className="page-container hero-layout">
          <motion.div
            initial={{ opacity: 0, y: 24 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ duration: 0.65 }}
            className="hero-copy"
          >
            <span className="eyebrow eyebrow-dark">
              Accommodation technology, reimagined
            </span>
            <h1>
              A Smarter Way to Experience <span>PG Living.</span>
            </h1>
            <p>
              PGPulse brings discovery, stay information, tenant support and
              PG operations into one thoughtfully organised experience.
            </p>
            <div className="hero-actions">
              <a className="button button-primary" href="#platform">
                Explore PGPulse <ArrowIcon />
              </a>
              <a className="button button-ghost" href="#download">
                Download the App
              </a>
            </div>
            <div className="hero-proof">
              <span>
                <b>One</b> connected platform
              </span>
              <i />
              <span>
                <b>Three</b> user experiences
              </span>
            </div>
          </motion.div>

          <motion.div
            initial={{ opacity: 0, scale: 0.94, y: 30 }}
            animate={{ opacity: 1, scale: 1, y: 0 }}
            transition={{ duration: 0.75, delay: 0.12 }}
            className="hero-visual"
          >
            <BuildingVisual />
          </motion.div>
        </div>
      </section>

      <section className="section platform-section" id="platform">
        <div className="page-container">
          <motion.div {...reveal} className="section-heading heading-wide">
            <span className="eyebrow">The PGPulse platform</span>
            <h2>One Platform. More Organised PG Operations.</h2>
            <p>
              PGPulse connects the people and everyday details behind a PG,
              turning scattered information into a clear, shared rhythm.
            </p>
          </motion.div>

          <div className="platform-grid">
            {[
              {
                number: "01",
                title: "A clearer tenant journey",
                copy:
                  "Discovery, stay information and complaint support stay in one focused experience.",
                icon: "⌕",
              },
              {
                number: "02",
                title: "A stronger operational view",
                copy:
                  "Owners organise property, tenant and complaint information without losing context.",
                icon: "⌂",
              },
              {
                number: "03",
                title: "A more responsive PG team",
                copy:
                  "Wardens handle assigned responsibilities with a practical daily view.",
                icon: "✓",
              },
            ].map((card, index) => (
              <motion.article
                key={card.title}
                {...reveal}
                transition={{ duration: 0.65, delay: index * 0.08 }}
                className="platform-card"
              >
                <span className="platform-number">{card.number}</span>
                <span className="platform-icon">{card.icon}</span>
                <h3>{card.title}</h3>
                <p>{card.copy}</p>
              </motion.article>
            ))}
          </div>
        </div>
      </section>

      <section className="section roles-section" id="roles">
        <div className="page-container">
          <motion.div {...reveal} className="section-heading">
            <span className="eyebrow">Designed for every role</span>
            <h2>Three perspectives. One connected PG experience.</h2>
          </motion.div>

          <div className="role-stack">
            {roleSections.map((role, index) => (
              <motion.article
                key={role.kicker}
                {...reveal}
                className={`role-row role-${role.tone}`}
              >
                <div className="role-copy">
                  <span className="role-kicker">{role.kicker}</span>
                  <h3>{role.title}</h3>
                  <p>{role.copy}</p>
                  <ul>
                    {role.points.map((point) => (
                      <li key={point}>
                        <span>
                          <CheckIcon />
                        </span>
                        {point}
                      </li>
                    ))}
                  </ul>
                </div>
                <div className="role-visual">
                  <div className="role-visual-glow" />
                  <div className="role-image-frame">
                    <Image
                      src={role.image}
                      alt={role.alt}
                      width={900}
                      height={760}
                    />
                  </div>
                  <span className="role-index">0{index + 1}</span>
                </div>
              </motion.article>
            ))}
          </div>
        </div>
      </section>

      <section className="section owner-partnership-section" id="owner-partnership">
        <div className="page-container">
          <motion.div {...reveal} className="owner-partnership-panel">
            <div className="owner-partnership-copy">
              <span className="eyebrow">For PG Owners</span>
              <h2>Are you a PG Owner?</h2>
              <p>
                Bring your PG property to PGPulse and manage your operations
                smarter.
              </p>
              <a
                className="button button-primary"
                href={ownerEnquiryUrl}
                target="_blank"
                rel="noopener noreferrer"
              >
                List Your PG with PGPulse <ArrowIcon />
              </a>
            </div>

            <div className="owner-contact-options">
              <span className="owner-contact-label">Direct business contact</span>
              <a
                href="https://wa.me/917904603620"
                target="_blank"
                rel="noopener noreferrer"
              >
                <span>WhatsApp</span>
                <strong>+91 79046 03620</strong>
              </a>
              <a href="mailto:nandhagopal3710@gmail.com">
                <span>Email</span>
                <strong>nandhagopal3710@gmail.com</strong>
              </a>
            </div>
          </motion.div>
        </div>
      </section>

      <section className="section process-section" id="how-it-works">
        <div className="page-container">
          <motion.div {...reveal} className="section-heading heading-light">
            <span className="eyebrow eyebrow-dark">How it works</span>
            <h2>From first discovery to daily organisation.</h2>
            <p>
              PGPulse gives each role a clear path while keeping the larger PG
              experience connected.
            </p>
          </motion.div>

          <div className="process-grid">
            {processSteps.map((step, index) => (
              <motion.article
                key={step.number}
                {...reveal}
                transition={{ duration: 0.65, delay: index * 0.1 }}
                className="process-card"
              >
                <span className="process-number">{step.number}</span>
                <div className="process-orbit">
                  <span>{index === 0 ? "⌕" : index === 1 ? "↔" : "✓"}</span>
                </div>
                <h3>{step.title}</h3>
                <p>{step.copy}</p>
              </motion.article>
            ))}
          </div>
        </div>
      </section>

      <section className="section showcase-section" id="app">
        <div className="page-container">
          <motion.div {...reveal} className="showcase-heading">
            <div>
              <span className="eyebrow">The PGPulse app</span>
              <h2>Designed around real PG moments.</h2>
            </div>
            <p>
              A preview of the current PGPulse experience, presented through
              the genuine website assets already in the project.
            </p>
          </motion.div>

          <div className="phone-showcase">
            <motion.div {...reveal} className="phone-wrap phone-left">
              <PhoneMockup
                src="/images/tenant-discover.png"
                alt="PGPulse tenant discovery preview"
              />
              <span>Discover</span>
            </motion.div>
            <motion.div
              {...reveal}
              transition={{ duration: 0.65, delay: 0.08 }}
              className="phone-wrap phone-center"
            >
              <PhoneMockup
                src="/images/tenant-connect.png"
                alt="PGPulse PG connection preview"
              />
              <span>Connect</span>
            </motion.div>
            <motion.div
              {...reveal}
              transition={{ duration: 0.65, delay: 0.16 }}
              className="phone-wrap phone-right"
            >
              <PhoneMockup
                src="/images/tenant-compare.png"
                alt="PGPulse accommodation comparison preview"
              />
              <span>Compare</span>
            </motion.div>
          </div>
        </div>
      </section>

      <section className="download-section" id="download">
        <div className="page-container">
          <motion.div {...reveal} className="download-panel">
            <div className="download-rings" />
            <div className="download-copy">
              <span className="eyebrow eyebrow-dark">PGPulse for Android</span>
              <h2>Your PG Experience, Organised.</h2>
              <p>
                A simpler, smarter way to stay connected to PG living is being
                prepared for Android.
              </p>
              <div className="store-status" aria-label="Google Play Store download coming soon">
                <span className="play-mark">▶</span>
                <span>
                  <small>Google Play Store</small>
                  <b>Coming soon</b>
                </span>
              </div>
            </div>
            <div className="download-device">
              <div className="download-phone">
                <div className="download-phone-screen">
                  <Logo compact />
                  <strong>PGPulse</strong>
                  <span>One platform for PG living</span>
                  <i />
                </div>
              </div>
            </div>
          </motion.div>
        </div>
      </section>

      <footer>
        <div className="page-container footer-layout">
          <div>
            <Logo inverse />
            <p>
              A smarter, simpler PG experience for tenants, owners and wardens.
            </p>
          </div>
          <div className="footer-links">
            <div>
              <b>Explore</b>
              <a href="#platform">Platform</a>
              <a href="#roles">Roles</a>
              <a href="#owner-partnership">For PG Owners</a>
              <a href="#app">App preview</a>
            </div>
            <div>
              <b>PGPulse</b>
              <a href="#how-it-works">How it works</a>
              <a href="#download">Download</a>
            </div>
          </div>
        </div>
        <div className="page-container footer-bottom">
          © {new Date().getFullYear()} PGPulse. Made for modern PG living.
        </div>
      </footer>
    </main>
  );
}
