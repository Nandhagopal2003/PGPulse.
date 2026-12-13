import Image from "next/image";

type LogoProps = {
  inverse?: boolean;
  compact?: boolean;
};

export function Logo({ inverse = false, compact = false }: LogoProps) {
  return (
    <span className="flex items-center gap-3">
      <Image
        src="/images/pgpulse-mark.png"
        alt="PGPulse"
        width={44}
        height={44}
        priority
        className="h-10 w-10 rounded-xl object-contain"
      />
      {!compact && (
        <span
          className={`text-xl font-bold tracking-tight ${
            inverse ? "text-white" : "text-[#0c1b34]"
          }`}
        >
          PGPulse
        </span>
      )}
    </span>
  );
}
