import { useCallback, useEffect, useRef, useState } from 'react';
import type React from 'react';

/**
 * Keyboard for the app's dropdowns (AppSelect, Select, MultiSelectFilter), like a native select:
 *   closed, on the button:  ↓ ↑ Enter Space open the list (a letter opens it too)
 *   open:                   ↓ ↑ move, Home / End / PageUp / PageDown jump, Enter chooses, Space chooses (when not
 *                           typing in the search box), a letter jumps to the next option starting with it (when the
 *                           list has no search box), Esc closes and returns to the button, Tab closes and moves on.
 * The list is rendered in a portal, so the keys are read on the document while it is open; focus stays on the button
 * or the list's search box. Each option carries data-list-index so the active one is scrolled into view.
 */
interface Options {
  isOpen: boolean;
  /** How many options the open list shows (in display order). */
  count: number;
  /** The option labels in display order (for jumping by letter). */
  labels: string[];
  /** The option to start on when the list opens (e.g. the selected one); -1 for none. */
  startIndex: number;
  open: () => void;
  close: () => void;
  /** Choose the option at this display index. */
  choose: (index: number) => void;
  /** Whether choosing closes the list (single select) or keeps it open (multi select). */
  closeOnChoose: boolean;
  /** Is option `index` disabled? */
  isDisabled?: (index: number) => boolean;
  triggerRef: React.RefObject<HTMLElement | null>;
  listRef: React.RefObject<HTMLElement | null>;
}

export function useListKeyboard({ isOpen, count, labels, startIndex, open, close, choose, closeOnChoose, isDisabled, triggerRef, listRef }: Options) {
  const [active, setActive] = useState(-1);
  const typed = useRef({ text: '', at: 0 });

  // Start on the selected option when the list opens; back to the top when the list changes (search).
  useEffect(() => { if (isOpen) setActive(startIndex >= 0 ? startIndex : count > 0 ? 0 : -1); }, [isOpen]); // eslint-disable-line react-hooks/exhaustive-deps
  const listKey = labels.join('\u0001');
  useEffect(() => { if (isOpen) setActive(count > 0 ? 0 : -1); }, [listKey]); // eslint-disable-line react-hooks/exhaustive-deps

  // Keep the active option in view.
  useEffect(() => {
    if (!isOpen || active < 0) return;
    const el = listRef.current?.querySelector<HTMLElement>(`[data-list-index="${active}"]`);
    el?.scrollIntoView?.({ block: 'nearest' });
  }, [active, isOpen, listRef]);

  const step = useCallback((from: number, delta: number) => {
    if (count <= 0) return -1;
    let i = from;
    for (let n = 0; n < count; n += 1) {
      i = Math.max(0, Math.min(count - 1, i + delta));
      if (!isDisabled?.(i)) return i;
      if (i === 0 || i === count - 1) break;
    }
    return from;
  }, [count, isDisabled]);

  const closeAndFocus = useCallback(() => {
    close();
    window.requestAnimationFrame(() => triggerRef.current?.focus());
  }, [close, triggerRef]);

  useEffect(() => {
    if (!isOpen) return undefined;
    const onKey = (e: KeyboardEvent) => {
      const inInput = (e.target as HTMLElement | null)?.tagName === 'INPUT';
      switch (e.key) {
        case 'ArrowDown': e.preventDefault(); setActive((a) => step(a < 0 ? -1 : a, 1)); return;
        case 'ArrowUp': e.preventDefault(); setActive((a) => step(a < 0 ? count : a, -1)); return;
        case 'Home': if (inInput) return; e.preventDefault(); setActive(step(-1, 1)); return;
        case 'End': if (inInput) return; e.preventDefault(); setActive(step(count, -1)); return;
        case 'PageDown': e.preventDefault(); setActive((a) => step(Math.min(count - 2, Math.max(a, 0) + 7), 1)); return;
        case 'PageUp': e.preventDefault(); setActive((a) => step(Math.max(1, Math.max(a, 0) - 7), -1)); return;
        case 'Enter':
          e.preventDefault();
          if (active >= 0 && active < count && !isDisabled?.(active)) {
            choose(active);
            if (closeOnChoose) closeAndFocus();
          }
          return;
        case ' ':
          if (inInput) return; // a space in the search box
          e.preventDefault();
          if (active >= 0 && active < count && !isDisabled?.(active)) {
            choose(active);
            if (closeOnChoose) closeAndFocus();
          }
          return;
        case 'Escape': e.preventDefault(); e.stopPropagation(); closeAndFocus(); return;
        case 'Tab': close(); return;
        default:
          // Jump by letter when there is no search box to type in.
          if (!inInput && e.key.length === 1 && /\S/.test(e.key) && !e.ctrlKey && !e.metaKey && !e.altKey) {
            const now = Date.now();
            typed.current = { text: now - typed.current.at < 700 ? typed.current.text + e.key.toLowerCase() : e.key.toLowerCase(), at: now };
            const prefix = typed.current.text;
            const begin = prefix.length > 1 ? Math.max(active, 0) : active + 1;
            for (let n = 0; n < count; n += 1) {
              const i = (begin + n) % count;
              if (!isDisabled?.(i) && String(labels[i] ?? '').trim().toLowerCase().startsWith(prefix)) { setActive(i); break; }
            }
          }
      }
    };
    document.addEventListener('keydown', onKey, true);
    return () => document.removeEventListener('keydown', onKey, true);
  }, [isOpen, active, count, labels, choose, closeOnChoose, close, closeAndFocus, step, isDisabled]);

  /** On the dropdown's button: opens the list from the keyboard. */
  const onTriggerKeyDown = useCallback((e: React.KeyboardEvent) => {
    if (isOpen) return;
    if (e.key === 'ArrowDown' || e.key === 'ArrowUp' || e.key === 'Enter' || e.key === ' ') {
      e.preventDefault();
      open();
    }
  }, [isOpen, open]);

  return { active, setActive, onTriggerKeyDown };
}
