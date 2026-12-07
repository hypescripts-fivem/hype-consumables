const HIDE_AFTER = 800;
const timers = new WeakMap<Element, ReturnType<typeof setTimeout>>();

function onScroll(event: Event) {
    const target = event.target;
    if (!(target instanceof Element) || !target.closest('.admin, body > div.fixed')) return;

    target.classList.add('is-scrolling');
    clearTimeout(timers.get(target));
    timers.set(target, setTimeout(() => target.classList.remove('is-scrolling'), HIDE_AFTER));
}

export function watchScrollbars(): () => void {
    window.addEventListener('scroll', onScroll, { capture: true, passive: true });
    return () => window.removeEventListener('scroll', onScroll, { capture: true });
}
