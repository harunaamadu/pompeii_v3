"use client";
import { useEffect, useState, useTransition, type FormEvent } from "react";
import { CheckCircle2 } from "lucide-react";
import { saveSubscription, unsubscribe } from "@/server/newsletter";
import { Input } from "../ui/input";
import { Button } from "../ui/button";

const KEY = "pompeii-newsletter-v1";
const TOPICS = [
  { id: "drops", label: "New drops" },
  { id: "restocks", label: "Restocks & deals" },
  { id: "journal", label: "Studio notes" },
];
const DEFAULT_TOPICS = ["drops", "restocks"];
type Saved = { email: string; topics: string[]; token?: string };

const muted = "text-[#5E626A] dark:text-[#9CA3AF]";
const strong = "text-[#141517] dark:text-[#F3F4F6]";

export function NewsletterBanner() {
  const [saved, setSaved] = useState<Saved | null>(null);
  const [editing, setEditing] = useState(false);
  const [email, setEmail] = useState("");
  const [topics, setTopics] = useState(DEFAULT_TOPICS);
  const [error, setError] = useState("");
  const [pending, start] = useTransition();

  useEffect(() => {
    try {
      const stored: Saved | null = JSON.parse(
        localStorage.getItem(KEY) ?? "null",
      );
      // Read after mount so the server and first client render match.
      // eslint-disable-next-line react-hooks/set-state-in-effect
      if (stored?.email && Array.isArray(stored.topics)) setSaved(stored);
    } catch {}
  }, []);

  const remember = (next: Saved | null) => {
    setSaved(next);
    try {
      if (next) localStorage.setItem(KEY, JSON.stringify(next));
      else localStorage.removeItem(KEY);
    } catch {}
  };

  function submit(e: FormEvent) {
    e.preventDefault();
    setError("");
    start(async () => {
      try {
        const result = await saveSubscription({
          email,
          topics,
          token: saved?.token,
        });
        if (result.error) return setError(result.error);
        remember({
          email: email.trim().toLowerCase(),
          topics,
          token: result.token,
        });
        setEditing(false);
      } catch {
        setError("Something went wrong. Try again.");
      }
    });
  }

  function leave() {
    start(async () => {
      try {
        if (saved?.token) await unsubscribe(saved.token);
        remember(null);
        setEmail("");
        setTopics(DEFAULT_TOPICS);
      } catch {
        setError("Could not unsubscribe. Try again.");
      }
    });
  }

  return (
    <section className="pt-12">
      <div className="grid grid-cols-1 lg:grid-cols-12 items-center gap-8 bg-primary/10 border border-border rounded-xl px-6 sm:px-10 lg:px-12 py-10">
        <div className="lg:col-span-5 space-y-3">
          <p className={`text-xs font-medium ${muted}`}>
            Pompeii Studio Dispatch
          </p>
          <h2
            className={`font-display text-2xl sm:text-3xl font-extrabold leading-tight tracking-tight ${strong}`}
          >
            SUBSCRIBE TO THE NEWS
          </h2>
          <p
            className={`text-xs sm:text-sm leading-relaxed max-w-[38ch] ${muted}`}
          >
            Hear about restocks, limited runs and new releases.
          </p>
        </div>

        <div className="lg:col-span-7">
          {!saved || editing ? (
            <form onSubmit={submit} className="space-y-4 max-w-lg lg:ml-auto">
              <div
                className="flex flex-wrap items-center gap-2"
                role="group"
                aria-label="Newsletter topics"
              >
                {TOPICS.map((t) => {
                  const selected = topics.includes(t.id);
                  return (
                    <button
                      key={t.id}
                      type="button"
                      aria-pressed={selected}
                      onClick={() =>
                        setTopics(
                          selected
                            ? topics.filter((id) => id !== t.id)
                            : [...topics, t.id],
                        )
                      }
                      className={`px-3 py-1.5 rounded-md text-xs font-medium border transition-colors cursor-pointer ${
                        selected
                          ? "bg-primary text-primary-foreground border-primary"
                          : "bg-accent border-border hover:border-primary"
                      }`}
                    >
                      {t.label}
                    </button>
                  );
                })}
              </div>
              <div className="flex flex-col sm:flex-row gap-2.5">
                <Input
                  type="email"
                  required
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  placeholder="you@example.com"
                  aria-label="Email address"
                  className={`flex-1 h-11 bg-white text-sm ${strong}`}
                />
                <Button
                  variant="outline"
                  disabled={pending}
                  className="h-11 px-6 text-xs"
                >
                  {pending
                    ? "Saving..."
                    : editing
                      ? "Save preferences"
                      : "Subscribe"}
                </Button>
              </div>
              <div className="flex justify-between gap-4 min-h-4.5">
                <p
                  role="status"
                  className={
                    error
                      ? "text-xs font-medium text-destructive"
                      : `text-[11px] ${muted}`
                  }
                >
                  {error || "No spam. Unsubscribe anytime."}
                </p>
                {editing && (
                  <button
                    type="button"
                    onClick={() => setEditing(false)}
                    className={`text-xs font-medium hover:underline cursor-pointer ${muted}`}
                  >
                    Cancel
                  </button>
                )}
              </div>
            </form>
          ) : (
            <div className="max-w-lg lg:ml-auto bg-white dark:bg-[#221F1C] border border-[#E6DDD3] dark:border-[#342F2A] rounded-xl p-5 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
              <div className="flex items-start gap-3 min-w-0">
                <CheckCircle2 className="w-5 h-5 text-emerald-600 dark:text-emerald-400 shrink-0 mt-0.5" />
                <div className="min-w-0">
                  <p className={`text-sm font-semibold truncate ${strong}`}>
                    Subscribed: {saved.email}
                  </p>
                  <p className={`mt-0.5 text-xs ${muted}`}>
                    {saved.token
                      ? `Topics: ${saved.topics.map((id) => TOPICS.find((t) => t.id === id)?.label ?? id).join(" · ")}`
                      : "You’re on the list."}
                  </p>
                  {error && (
                    <p role="alert" className="text-xs text-destructive">
                      {error}
                    </p>
                  )}
                </div>
              </div>
              {saved.token && (
                <div className="flex items-center gap-3 shrink-0 text-xs font-medium">
                  <button
                    type="button"
                    onClick={() => {
                      setEmail(saved.email);
                      setTopics(saved.topics);
                      setEditing(true);
                    }}
                    className={`cursor-pointer hover:text-primary ${strong}`}
                  >
                    Preferences
                  </button>
                  <button
                    type="button"
                    onClick={leave}
                    disabled={pending}
                    className="text-destructive hover:underline cursor-pointer"
                  >
                    Unsubscribe
                  </button>
                </div>
              )}
            </div>
          )}
        </div>
      </div>
    </section>
  );
}
