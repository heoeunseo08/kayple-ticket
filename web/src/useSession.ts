import { useSyncExternalStore } from 'react';
import { getSession, subscribe } from './api';
export const useSession = () => useSyncExternalStore(subscribe, getSession);
