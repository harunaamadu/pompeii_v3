"use client";

import { useLayoutEffect, useRef, type ComponentProps } from "react";
import gsap from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";

gsap.registerPlugin(ScrollTrigger);

/** v2's scroll reveal for one section, including `data-reveal-stagger` children. */
export function SectionReveal(props: ComponentProps<"section">) {
  const ref = useRef<HTMLElement>(null);

  useLayoutEffect(() => {
    const section = ref.current;
    if (!section) return;

    const mm = gsap.matchMedia();
    mm.add("(prefers-reduced-motion: no-preference)", () => {
      const reveal = (
        targets: gsap.TweenTarget,
        trigger: Element,
        y: number,
        stagger = 0,
      ) =>
        gsap.fromTo(
          targets,
          { autoAlpha: 0, y },
          {
            autoAlpha: 1,
            y: 0,
            duration: stagger ? 0.55 : 0.7,
            stagger,
            ease: stagger ? "power2.out" : "power3.out",
            clearProps: "transform,opacity,visibility",
            scrollTrigger: { trigger, start: "top 90%", once: true },
          },
        );

      reveal(section, section, 28);
      section.querySelectorAll("[data-reveal-stagger]").forEach((group) => {
        reveal(Array.from(group.children), group, 18, 0.055);
      });
    });

    return () => mm.revert();
  }, []);

  return <section ref={ref} {...props} />;
}
