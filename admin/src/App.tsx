import { type FormEvent, useEffect, useMemo, useState } from "react";
import "./App.css";
import "./styles/theme.css";
import MainLayout from "./components/layout/MainLayout";
import MapAdmin from "./views/map/MapAdmin";

const API_BASE =
  import.meta.env.VITE_API_URL ??
  "http://uis-go-dev-alb-1802958566.us-east-1.elb.amazonaws.com";
const STORAGE_KEY = "uisgo_admin_token";

type QuestionGroupTag = {
  id: string;
  name: string;
};

type Question = {
  id: string;
  title: string;
  body: string;
  category: string;
  reward_credits: number;
  reward_coins: number;
  groups: QuestionGroupTag[];
  is_global: boolean;
};

type QuestionResponseItem = {
  id: string;
  question_id: string;
  question_title: string;
  student_email: string;
  student_name?: string | null;
  answer?: unknown;
  credits_awarded: number;
  coins_awarded: number;
  created_at: string;
  groups: QuestionGroupTag[];
  is_global: boolean;
};

type GroupSummary = {
  id: string;
  name: string;
  subject?: string | null;
  created_at: string;
  student_count: number;
  owner_email: string;
  owner_name?: string | null;
};

type GroupQuestion = {
  id: string;
  title: string;
  category: string;
  reward_credits: number;
};

type GroupDetail = GroupSummary & {
  invite_code?: string | null;
  web_join?: string | null;
  deep_link?: string | null;
  qr_png?: string | null;
  questions: GroupQuestion[];
};

type UserProfile = {
  email: string;
  full_name?: string | null;
  role:
    | "student"
    | "professor"
    | "superuser"
    | "communications"
    | "market_manager";
  coins_balance?: number;
  created_at: string;
};

type NewsArticle = {
  id: string;
  title: string;
  subtitle?: string | null;
  body: string;
  category: string;
  tag?: string | null;
  image_url?: string | null;
  thumbnail_url?: string | null;
  hero_image_url?: string | null;
  cta_url?: string | null;
  published: boolean;
  publish_at?: string | null;
  created_at: string;
  updated_at: string;
};

type NewsFormState = {
  title: string;
  subtitle: string;
  body: string;
  category: string;
  tag: string;
  imageUrl: string;
  thumbnailUrl: string;
  heroImageUrl: string;
  ctaUrl: string;
  publishAt: string;
};

const defaultQuestionForm = {
  title: "",
  body: "",
  category: "General",
  rewardCredits: 0,
  rewardCoins: 0,
  isGlobal: false,
  groupIds: [] as string[],
};

const defaultGroupForm = {
  name: "",
  subject: "",
};

const defaultNewsForm: NewsFormState = {
  title: "",
  subtitle: "",
  body: "",
  category: "General",
  tag: "",
  imageUrl: "",
  thumbnailUrl: "",
  heroImageUrl: "",
  ctaUrl: "",
  publishAt: "",
};

type MapPlace = {
  id: string;
  owner_id: string;
  name: string;
  category: string;
  kind: string;
  description?: string | null;
  thumbnail_url?: string | null;
  hero_image_url?: string | null;
  location?: Record<string, unknown> | null;
  contact?: Record<string, unknown> | null;
  tags?: string[];
  is_public: boolean;
  is_verified: boolean;
  status: string;
  created_at: string;
};

type MapProduct = {
  id: string;
  place_id: string;
  name: string;
  description?: string | null;
  price?: number | null;
  image_url?: string | null;
  cta_url?: string | null;
  order_index?: number | null;
  created_at: string;
};

type MapEventItem = {
  id: string;
  owner_id: string;
  place_id?: string | null;
  title: string;
  subtitle?: string | null;
  description?: string | null;
  category: string;
  start_at: string;
  end_at: string;
  location?: Record<string, unknown> | null;
  contact?: Record<string, unknown> | null;
  banner_url?: string | null;
  visibility: string;
  is_featured: boolean;
  created_at: string;
};

type MapCatalog = {
  place_types: string[];
  place_categories: string[];
  event_categories: string[];
};

const defaultPlaceForm = {
  name: "",
  category: "Comida",
  kind: "store",
  description: "",
  thumbnailUrl: "",
  heroImageUrl: "",
  lat: "",
  lng: "",
  phone: "",
  whatsapp: "",
  instagram: "",
  email: "",
  tags: "",
};

const defaultProductForm = {
  name: "",
  description: "",
  price: "",
  imageUrl: "",
  ctaUrl: "",
};

const defaultEventForm = {
  title: "",
  subtitle: "",
  description: "",
  category: "Cultural",
  startAt: "",
  endAt: "",
  bannerUrl: "",
  placeId: "",
  lat: "",
  lng: "",
  whatsapp: "",
  link: "",
};

function App() {
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [fullName, setFullName] = useState("");
  const [token, setToken] = useState<string | null>(() =>
    localStorage.getItem(STORAGE_KEY),
  );
  const [status, setStatus] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);
  const [isRegister, setIsRegister] = useState(false);

  const [profile, setProfile] = useState<UserProfile | null>(null);
  const [groups, setGroups] = useState<GroupSummary[]>([]);
  const [groupQuery, setGroupQuery] = useState("");
  const [selectedGroup, setSelectedGroup] = useState<GroupDetail | null>(null);
  const [questions, setQuestions] = useState<Question[]>([]);
  const [questionForm, setQuestionForm] = useState({ ...defaultQuestionForm });
  const [groupForm, setGroupForm] = useState(defaultGroupForm);
  const [qrPreview, setQrPreview] = useState<string | null>(null);
  const [responses, setResponses] = useState<QuestionResponseItem[]>([]);
  const [responsesLoading, setResponsesLoading] = useState(false);
  const [news, setNews] = useState<NewsArticle[]>([]);
  const [newsForm, setNewsForm] = useState<NewsFormState>({
    ...defaultNewsForm,
  });
  const [editingNewsId, setEditingNewsId] = useState<string | null>(null);
  const [registerRole, setRegisterRole] = useState<
    "professor" | "communications" | "market_manager"
  >("professor");
  const [newsFilter, setNewsFilter] = useState<"all" | "published" | "drafts">(
    "all",
  );
  const [mapCatalog, setMapCatalog] = useState<MapCatalog | null>(null);
  const [mapPlaces, setMapPlaces] = useState<MapPlace[]>([]);
  const [mapEvents, setMapEvents] = useState<MapEventItem[]>([]);
  const [placeForm, setPlaceForm] = useState(defaultPlaceForm);
  const [productForm, setProductForm] = useState(defaultProductForm);
  const [eventForm, setEventForm] = useState(defaultEventForm);
  const [selectedPlaceForProducts, setSelectedPlaceForProducts] =
    useState<MapPlace | null>(null);
  const [placeProducts, setPlaceProducts] = useState<MapProduct[]>([]);

  const isCommunications = profile?.role === "communications";
  const isMarketManager = profile?.role === "market_manager";
  const marketplaces = useMemo(
    () => mapPlaces.filter((place) => place.kind !== "spot"),
    [mapPlaces],
  );
  const generalSpots = useMemo(
    () => mapPlaces.filter((place) => place.kind === "spot"),
    [mapPlaces],
  );
  const filteredGroups = useMemo(() => {
    const q = groupQuery.trim().toLowerCase();
    if (!q) return groups;
    return groups.filter(
      (g) =>
        g.name.toLowerCase().includes(q) ||
        (g.subject ?? "").toLowerCase().includes(q) ||
        (g.owner_name ?? "").toLowerCase().includes(q),
    );
  }, [groupQuery, groups]);

  useEffect(() => {
    if (!token) return;
    localStorage.setItem(STORAGE_KEY, token);
    refreshAll();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [token]);

  useEffect(() => {
    return () => {
      if (qrPreview) URL.revokeObjectURL(qrPreview);
    };
  }, [qrPreview]);

  useEffect(() => {
    if (!token || !profile || isCommunications || isMarketManager) return;
    fetchResponses(selectedGroup?.id ?? null);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [selectedGroup?.id, token, profile, isCommunications, isMarketManager]);

  useEffect(() => {
    if (!selectedGroup) return;
    setQuestionForm((prev) => {
      if (prev.groupIds.length === 0) {
        return { ...prev, groupIds: [selectedGroup.id] };
      }
      return prev;
    });
  }, [selectedGroup]);

  useEffect(() => {
    if (!selectedPlaceForProducts) return;
    void fetchPlaceProducts(selectedPlaceForProducts.id);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [selectedPlaceForProducts?.id, token]);

  useEffect(() => {
    if (!isMarketManager) return;
    if (!selectedPlaceForProducts) {
      const firstMarket = marketplaces[0];
      if (firstMarket) {
        setSelectedPlaceForProducts(firstMarket);
      }
      return;
    }
    const stillExists = marketplaces.some(
      (place) => place.id === selectedPlaceForProducts.id,
    );
    if (!stillExists) {
      const fallback = marketplaces[0] ?? null;
      setSelectedPlaceForProducts(fallback);
      if (!fallback) {
        setPlaceProducts([]);
      }
    }
  }, [isMarketManager, marketplaces, selectedPlaceForProducts]);

  const authorizedFetch = async (path: string, init: RequestInit = {}) => {
    if (!token) throw new Error("No hay sesión activa");
    const headers = new Headers(init.headers || {});
    headers.set("Authorization", `Bearer ${token}`);
    if (init.body && !headers.has("Content-Type")) {
      headers.set("Content-Type", "application/json");
    }
    const response = await fetch(`${API_BASE}${path}`, { ...init, headers });
    if (!response.ok) {
      const detail = await response.json().catch(() => ({}));
      throw new Error(detail?.detail ?? `Error ${response.status}`);
    }
    return response;
  };

  const refreshAll = async () => {
    try {
      setStatus(null);
      const profileData = await fetchProfile();
      if (profileData.role === "communications") {
        await fetchNews();
      } else if (profileData.role === "market_manager") {
        await Promise.all([
          fetchMapCatalog(),
          fetchMapPlaces(),
          fetchMapEvents(),
        ]);
      } else {
        await Promise.all([fetchGroups(), fetchQuestions()]);
        await fetchResponses(null);
      }
    } catch (error) {
      setStatus((error as Error).message);
    }
  };

  const fetchProfile = async () => {
    const res = await authorizedFetch("/users/me");
    const data = (await res.json()) as UserProfile;
    setProfile(data);
    return data;
  };

  const fetchGroups = async () => {
    const res = await authorizedFetch("/groups");
    const data = (await res.json()) as GroupSummary[];
    setGroups(data);
    if (data.length > 0) {
      await selectGroup(data[0].id);
    } else {
      setSelectedGroup(null);
      setQrPreview(null);
    }
  };

  const fetchGroupDetail = async (groupId: string) => {
    const res = await authorizedFetch(`/groups/${groupId}`);
    const detail = (await res.json()) as GroupDetail;
    setSelectedGroup(detail);
    await loadQr(detail);
  };

  const fetchQuestions = async () => {
    const res = await authorizedFetch("/questions?limit=200");
    const data = (await res.json()) as Question[];
    setQuestions(data);
  };

  const fetchNews = async () => {
    try {
      const [publishedRes, draftsRes] = await Promise.all([
        authorizedFetch("/news?limit=200"),
        authorizedFetch("/news?limit=200&published=false"),
      ]);
      const publishedData = (await publishedRes.json()) as NewsArticle[];
      const draftsData = (await draftsRes.json()) as NewsArticle[];
      const merged = [...publishedData, ...draftsData];
      const byId = new Map<string, NewsArticle>();
      merged.forEach((article) => byId.set(article.id, article));
      const sorted = Array.from(byId.values()).sort(
        (a, b) =>
          new Date(b.created_at).getTime() - new Date(a.created_at).getTime(),
      );
      setNews(sorted);
    } catch (error) {
      setStatus((error as Error).message);
    }
  };

  const fetchMapCatalog = async () => {
    const res = await authorizedFetch("/places/catalog");
    const data = (await res.json()) as MapCatalog;
    setMapCatalog(data);
  };

  const fetchMapPlaces = async () => {
    const res = await authorizedFetch(
      "/places?include_inactive=true&limit=200",
    );
    const data = (await res.json()) as MapPlace[];
    setMapPlaces(data);
  };

  const fetchMapEvents = async () => {
    const res = await authorizedFetch(
      "/places/events?include_expired=true&limit=200",
    );
    const data = (await res.json()) as MapEventItem[];
    setMapEvents(data);
  };

  const fetchPlaceProducts = async (placeId: string) => {
    const res = await authorizedFetch(`/places/${placeId}/products`);
    const data = (await res.json()) as MapProduct[];
    setPlaceProducts(data);
  };

  const toInputDateTime = (value?: string | null) => {
    if (!value) return "";
    const date = new Date(value);
    return `${date.toISOString().slice(0, 16)}`;
  };

  const handleNewsSubmit = async (event: FormEvent) => {
    event.preventDefault();
    if (!newsForm.title.trim() || !newsForm.body.trim()) {
      setStatus("Completa el título y el contenido de la noticia.");
      return;
    }
    setLoading(true);
    try {
      const payload = {
        title: newsForm.title.trim(),
        subtitle: newsForm.subtitle.trim() || null,
        body: newsForm.body.trim(),
        category: newsForm.category.trim() || "General",
        tag: newsForm.tag.trim() || null,
        image_url: newsForm.imageUrl.trim() || null,
        thumbnail_url: newsForm.thumbnailUrl.trim() || null,
        hero_image_url: newsForm.heroImageUrl.trim() || null,
        cta_url: newsForm.ctaUrl.trim() || null,
        publish_at: newsForm.publishAt
          ? new Date(newsForm.publishAt).toISOString()
          : null,
      };
      if (editingNewsId) {
        await authorizedFetch(`/news/${editingNewsId}`, {
          method: "PATCH",
          body: JSON.stringify(payload),
        });
        setStatus("Noticia actualizada correctamente.");
      } else {
        await authorizedFetch("/news", {
          method: "POST",
          body: JSON.stringify(payload),
        });
        setStatus("Noticia creada como borrador.");
      }
      setNewsForm({ ...defaultNewsForm });
      setEditingNewsId(null);
      await fetchNews();
    } catch (error) {
      setStatus((error as Error).message);
    } finally {
      setLoading(false);
    }
  };

  const handleDeleteNews = async (id: string) => {
    if (!confirm("¿Eliminar esta noticia?")) return;
    setLoading(true);
    try {
      await authorizedFetch(`/news/${id}`, { method: "DELETE" });
      await fetchNews();
      setStatus("Noticia eliminada.");
    } catch (error) {
      setStatus((error as Error).message);
    } finally {
      setLoading(false);
    }
  };

  const handlePlaceSubmit = async (event: FormEvent) => {
    event.preventDefault();
    setLoading(true);
    try {
      const location =
        placeForm.lat && placeForm.lng
          ? {
              lat: Number(placeForm.lat),
              lng: Number(placeForm.lng),
            }
          : null;
      const contact: Record<string, string> = {};
      if (placeForm.phone) contact.phone = placeForm.phone;
      if (placeForm.whatsapp) contact.whatsapp = placeForm.whatsapp;
      if (placeForm.instagram) contact.instagram = placeForm.instagram;
      if (placeForm.email) contact.email = placeForm.email;
      const payload = {
        name: placeForm.name.trim(),
        category: placeForm.category,
        kind: placeForm.kind,
        description: placeForm.description.trim() || null,
        thumbnail_url: placeForm.thumbnailUrl.trim() || null,
        hero_image_url: placeForm.heroImageUrl.trim() || null,
        location,
        contact: Object.keys(contact).length ? contact : null,
        tags: placeForm.tags
          .split(",")
          .map((tag) => tag.trim())
          .filter(Boolean),
      };
      await authorizedFetch("/places", {
        method: "POST",
        body: JSON.stringify(payload),
      });
      setPlaceForm(defaultPlaceForm);
      await fetchMapPlaces();
      setStatus("Marketplace creado exitosamente.");
    } catch (error) {
      setStatus((error as Error).message);
    } finally {
      setLoading(false);
    }
  };

  const handleDeletePlace = async (placeId: string) => {
    if (
      !confirm("¿Eliminar este marketplace? Esta acción no se puede deshacer.")
    )
      return;
    try {
      await authorizedFetch(`/places/${placeId}`, { method: "DELETE" });
      if (selectedPlaceForProducts?.id === placeId) {
        setSelectedPlaceForProducts(null);
        setPlaceProducts([]);
      }
      await fetchMapPlaces();
      setStatus("Marketplace eliminado.");
    } catch (error) {
      setStatus((error as Error).message);
    }
  };

  const handleProductSubmit = async (event: FormEvent) => {
    event.preventDefault();
    if (!selectedPlaceForProducts) {
      setStatus("Selecciona primero un marketplace.");
      return;
    }
    setLoading(true);
    try {
      const payload = {
        name: productForm.name.trim(),
        description: productForm.description.trim() || null,
        price: productForm.price ? Number(productForm.price) : null,
        image_url: productForm.imageUrl.trim() || null,
        cta_url: productForm.ctaUrl.trim() || null,
      };
      await authorizedFetch(`/places/${selectedPlaceForProducts.id}/products`, {
        method: "POST",
        body: JSON.stringify(payload),
      });
      setProductForm(defaultProductForm);
      await fetchPlaceProducts(selectedPlaceForProducts.id);
      setStatus("Producto agregado.");
    } catch (error) {
      setStatus((error as Error).message);
    } finally {
      setLoading(false);
    }
  };

  const handleDeleteProduct = async (productId: string) => {
    if (!selectedPlaceForProducts) return;
    if (!confirm("¿Eliminar este producto?")) return;
    try {
      await authorizedFetch(
        `/places/${selectedPlaceForProducts.id}/products/${productId}`,
        { method: "DELETE" },
      );
      await fetchPlaceProducts(selectedPlaceForProducts.id);
    } catch (error) {
      setStatus((error as Error).message);
    }
  };

  const handleEventSubmit = async (event: FormEvent) => {
    event.preventDefault();
    setLoading(true);
    try {
      if (!eventForm.startAt || !eventForm.endAt) {
        throw new Error("Define fecha y hora para el evento.");
      }
      const location =
        eventForm.lat && eventForm.lng
          ? {
              lat: Number(eventForm.lat),
              lng: Number(eventForm.lng),
            }
          : null;
      const contact: Record<string, string> = {};
      if (eventForm.whatsapp) contact.whatsapp = eventForm.whatsapp;
      if (eventForm.link) contact.link = eventForm.link;
      const payload = {
        title: eventForm.title.trim(),
        subtitle: eventForm.subtitle.trim() || null,
        description: eventForm.description.trim() || null,
        category: eventForm.category,
        start_at: new Date(eventForm.startAt).toISOString(),
        end_at: new Date(eventForm.endAt).toISOString(),
        banner_url: eventForm.bannerUrl.trim() || null,
        place_id: eventForm.placeId || null,
        location,
        contact: Object.keys(contact).length ? contact : null,
      };
      await authorizedFetch("/places/events", {
        method: "POST",
        body: JSON.stringify(payload),
      });
      setEventForm(defaultEventForm);
      await fetchMapEvents();
      setStatus("Evento registrado.");
    } catch (error) {
      setStatus((error as Error).message);
    } finally {
      setLoading(false);
    }
  };

  const handleDeleteEvent = async (eventId: string) => {
    if (!confirm("¿Eliminar este evento?")) return;
    try {
      await authorizedFetch(`/places/events/${eventId}`, { method: "DELETE" });
      await fetchMapEvents();
      setStatus("Evento eliminado.");
    } catch (error) {
      setStatus((error as Error).message);
    }
  };

  const handleEditNews = (article: NewsArticle) => {
    setEditingNewsId(article.id);
    setNewsForm({
      title: article.title,
      subtitle: article.subtitle ?? "",
      body: article.body,
      category: article.category,
      tag: article.tag ?? "",
      imageUrl: article.image_url ?? "",
      thumbnailUrl: article.thumbnail_url ?? "",
      heroImageUrl: article.hero_image_url ?? "",
      ctaUrl: article.cta_url ?? "",
      publishAt: toInputDateTime(article.publish_at ?? null),
    });
  };

  const cancelNewsEdit = () => {
    setEditingNewsId(null);
    setNewsForm({ ...defaultNewsForm });
  };

  const handlePublishToggle = async (article: NewsArticle) => {
    try {
      if (article.published) {
        await authorizedFetch(`/news/${article.id}`, {
          method: "PATCH",
          body: JSON.stringify({ published: false }),
        });
        setStatus("La noticia volvió a borrador.");
      } else {
        await authorizedFetch(`/news/${article.id}/publish`, {
          method: "POST",
        });
        setStatus("Noticia publicada.");
      }
      await fetchNews();
    } catch (error) {
      setStatus((error as Error).message);
    }
  };

  const fetchResponses = async (groupId?: string | null) => {
    if (!token) return;
    setResponsesLoading(true);
    try {
      const params = new URLSearchParams({ limit: "100" });
      if (groupId) {
        params.set("group_id", groupId);
      }
      const res = await authorizedFetch(
        `/questions/responses?${params.toString()}`,
      );
      const data = (await res.json()) as QuestionResponseItem[];
      setResponses(data);
    } catch (error) {
      setStatus((error as Error).message);
    } finally {
      setResponsesLoading(false);
    }
  };

  const loadQr = async (detail: GroupDetail) => {
    if (!detail.qr_png || !token) {
      if (qrPreview) URL.revokeObjectURL(qrPreview);
      setQrPreview(null);
      return;
    }
    const headers = new Headers();
    headers.set("Authorization", `Bearer ${token}`);
    const response = await fetch(detail.qr_png, { headers });
    if (!response.ok) {
      throw new Error("No se pudo cargar el código QR");
    }
    const blob = await response.blob();
    if (qrPreview) URL.revokeObjectURL(qrPreview);
    setQrPreview(URL.createObjectURL(blob));
  };

  const handleLogin = async (event: FormEvent) => {
    event.preventDefault();
    setLoading(true);
    setStatus(null);
    try {
      const res = await fetch(`${API_BASE}/auth/login`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ email, password }),
      });
      if (!res.ok) {
        const detail = await res.json().catch(() => ({}));
        throw new Error(detail?.detail ?? "Credenciales inválidas");
      }
      const data = await res.json();
      setToken(data.access_token);
      setStatus("Autenticado correctamente.");
    } catch (error) {
      setStatus((error as Error).message);
    } finally {
      setLoading(false);
    }
  };

  const handleRegister = async (event: FormEvent) => {
    event.preventDefault();
    if (fullName.trim().length < 3) {
      setStatus("El nombre debe tener al menos 3 caracteres.");
      return;
    }
    setLoading(true);
    setStatus(null);
    try {
      const res = await fetch(`${API_BASE}/auth/register`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          full_name: fullName.trim(),
          email,
          password,
          role: registerRole,
        }),
      });
      if (!res.ok) {
        const detail = await res.json().catch(() => ({}));
        throw new Error(detail?.detail ?? "No pudimos crear la cuenta");
      }
      const data = await res.json();
      setToken(data.access_token);
      setStatus("Cuenta creada y sesión iniciada.");
      setFullName("");
    } catch (error) {
      setStatus((error as Error).message);
    } finally {
      setLoading(false);
    }
  };

  const selectGroup = async (groupId: string) => {
    setSelectedGroup(null);
    try {
      await fetchGroupDetail(groupId);
    } catch (error) {
      setStatus((error as Error).message);
    }
  };

  const handleCreateGroup = async (event: FormEvent) => {
    event.preventDefault();
    if (!groupForm.name.trim()) return;
    try {
      await authorizedFetch("/groups", {
        method: "POST",
        body: JSON.stringify({
          name: groupForm.name.trim(),
          subject: groupForm.subject.trim() || null,
        }),
      });
      setGroupForm(defaultGroupForm);
      await fetchGroups();
      setStatus("Grupo creado correctamente.");
    } catch (error) {
      setStatus((error as Error).message);
    }
  };

  const handleGenerateInvite = async () => {
    if (!selectedGroup) return;
    try {
      await authorizedFetch(`/groups/${selectedGroup.id}/invites`, {
        method: "POST",
        body: JSON.stringify({}),
      });
      await fetchGroupDetail(selectedGroup.id);
      setStatus("Nuevo enlace generado.");
    } catch (error) {
      setStatus((error as Error).message);
    }
  };

  const formatAnswer = (answer: unknown) => {
    if (answer === null || answer === undefined) return "—";
    if (typeof answer === "string") return answer;
    try {
      return JSON.stringify(answer);
    } catch {
      return String(answer);
    }
  };

  const toggleQuestionGroup = (groupId: string) => {
    setQuestionForm((prev) => {
      const exists = prev.groupIds.includes(groupId);
      const nextIds = exists
        ? prev.groupIds.filter((id) => id !== groupId)
        : [...prev.groupIds, groupId];
      return { ...prev, groupIds: nextIds };
    });
  };

  const handleQuestionCreate = async (event: FormEvent) => {
    event.preventDefault();
    if (!questionForm.isGlobal && questionForm.groupIds.length === 0) {
      setStatus("Selecciona al menos un grupo para la nueva pregunta.");
      return;
    }
    try {
      await authorizedFetch("/questions", {
        method: "POST",
        body: JSON.stringify({
          title: questionForm.title,
          body: questionForm.body,
          category: questionForm.category,
          reward_credits: questionForm.rewardCredits,
          reward_coins: questionForm.rewardCoins,
          group_ids: questionForm.isGlobal ? [] : questionForm.groupIds,
          is_global: questionForm.isGlobal,
        }),
      });
      const fallbackTargets = selectedGroup ? [selectedGroup.id] : [];
      setQuestionForm({
        ...defaultQuestionForm,
        groupIds: questionForm.isGlobal ? [] : fallbackTargets,
      });
      await fetchQuestions();
      if (selectedGroup) await fetchGroupDetail(selectedGroup.id);
      setStatus("Pregunta creada correctamente.");
    } catch (error) {
      setStatus((error as Error).message);
    }
  };

  const toggleAssignment = async (
    question: Question,
    shouldAssign: boolean,
  ) => {
    if (!selectedGroup) return;
    try {
      const baseIds = question.groups.map((group) => group.id);
      const nextIds = shouldAssign
        ? Array.from(new Set([...baseIds, selectedGroup.id]))
        : baseIds.filter((id) => id !== selectedGroup.id);
      if (!shouldAssign && nextIds.length === 0) {
        setStatus("Cada pregunta debe quedar asignada al menos a un grupo.");
        return;
      }
      const res = await authorizedFetch(`/questions/${question.id}/targets`, {
        method: "PUT",
        body: JSON.stringify({ group_ids: nextIds }),
      });
      const updated = (await res.json()) as Question;
      setQuestions((prev) =>
        prev.map((item) => (item.id === question.id ? updated : item)),
      );
      await fetchGroupDetail(selectedGroup.id);
    } catch (error) {
      setStatus((error as Error).message);
    }
  };

  const logout = () => {
    localStorage.removeItem(STORAGE_KEY);
    setToken(null);
    setProfile(null);
    setGroups([]);
    setQuestions([]);
    setSelectedGroup(null);
    setQrPreview(null);
    setNews([]);
    setNewsForm({ ...defaultNewsForm });
    setEditingNewsId(null);
    setResponses([]);
    setRegisterRole("professor");
    setStatus("Sesión cerrada.");
  };

  const questionCountByScope = useMemo(() => {
    const global = questions.filter((q) => q.is_global).length;
    const targeted = questions.length - global;
    return { global, targeted };
  }, [questions]);

  const filteredNews = useMemo(() => {
    if (newsFilter === "published") {
      return news.filter((article) => article.published);
    }
    if (newsFilter === "drafts") {
      return news.filter((article) => !article.published);
    }
    return news;
  }, [news, newsFilter]);

  const publishedNewsCount = useMemo(
    () => news.filter((article) => article.published).length,
    [news],
  );
  const draftNewsCount = news.length - publishedNewsCount;

  if (token && isMarketManager) {
    if (!profile) {
      return (
        <MainLayout>
          <main className="app app--dashboard">
            <section className="card">
              <p className="badge badge--green">Cargando</p>
              <h2>Cargando perfil…</h2>
              <p className="muted">Un momento mientras obtenemos tus datos.</p>
            </section>
          </main>
        </MainLayout>
      );
    }
    return (
      <MainLayout>
        <main className="app app--dashboard">
          <MapAdmin
            profile={profile}
            status={status}
            loading={loading}
            refreshAll={refreshAll}
            logout={logout}
            mapCatalog={mapCatalog}
            placeForm={placeForm}
            setPlaceForm={setPlaceForm}
            handlePlaceSubmit={handlePlaceSubmit}
            marketplaces={marketplaces}
            setSelectedPlaceForProducts={setSelectedPlaceForProducts}
            handleDeletePlace={handleDeletePlace}
            selectedPlaceForProducts={selectedPlaceForProducts}
            placeProducts={placeProducts}
            handleDeleteProduct={handleDeleteProduct}
            productForm={productForm}
            setProductForm={setProductForm}
            handleProductSubmit={handleProductSubmit}
            mapEvents={mapEvents}
            handleDeleteEvent={handleDeleteEvent}
            eventForm={eventForm}
            setEventForm={setEventForm}
            handleEventSubmit={handleEventSubmit}
            generalSpots={generalSpots}
          />
        </main>
      </MainLayout>
    );
  }

  return (
    <MainLayout>
      <main className={`app ${token ? "app--dashboard" : "app--login"}`}>
      {!token ? (
        <section className="login-card card">
          <header>
            <p className="badge">Panel Admin</p>
            <h1>UIS Go</h1>
            <p>
              Ingresa con tu cuenta professor o superuser para administrar el
              contenido que consume la app móvil.
            </p>
          </header>
          <div className="tabs">
            <button
              type="button"
              className={`tab ${!isRegister ? "active" : ""}`}
              onClick={() => setIsRegister(false)}
              disabled={loading || !isRegister}
            >
              Iniciar sesión
            </button>
            <button
              type="button"
              className={`tab ${isRegister ? "active" : ""}`}
              onClick={() => setIsRegister(true)}
              disabled={loading || isRegister}
            >
              Crear cuenta
            </button>
          </div>
          <form
            onSubmit={isRegister ? handleRegister : handleLogin}
            className="form"
          >
            {isRegister && (
              <label>
                Nombre completo
                <input
                  value={fullName}
                  onChange={(e) => setFullName(e.target.value)}
                  required
                />
              </label>
            )}
            <label>
              Correo
              <input
                type="email"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                required
              />
            </label>
            <label>
              Contraseña
              <input
                type="password"
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                required
              />
            </label>
            {isRegister && (
              <label>
                Rol
                <select
                  value={registerRole}
                  onChange={(e) =>
                    setRegisterRole(
                      e.target.value as
                        | "professor"
                        | "communications"
                        | "market_manager",
                    )
                  }
                >
                  <option value="professor">Profesor</option>
                  <option value="communications">Comunicaciones</option>
                  <option value="market_manager">Marketplace admin</option>
                </select>
              </label>
            )}
            <button type="submit" disabled={loading}>
              {isRegister ? "Registrarme" : "Iniciar sesión"}
            </button>
            {status && <p className="status status--info">{status}</p>}
          </form>
          <small>
            Puedes registrar cuentas para <strong>professor</strong>,{" "}
            <strong>comunicaciones</strong> o <strong>marketplace admin</strong>{" "}
            y administrar sus módulos dedicados.
          </small>
        </section>
      ) : (
        <div className="dashboard-grid">
          {isCommunications ? (
            <>
              <section className="card overview">
                <div>
                  <p className="badge badge--green">Sesión activa</p>
                  <h2>{profile?.full_name ?? profile?.email}</h2>
                  <p>Equipo de comunicaciones</p>
                </div>
                <div className="overview-actions">
                  <button onClick={refreshAll}>Refrescar datos</button>
                  <button className="outline" onClick={logout}>
                    Cerrar sesión
                  </button>
                </div>
                <div className="overview-stats">
                  <div>
                    <span>Publicadas</span>
                    <strong>{publishedNewsCount}</strong>
                  </div>
                  <div>
                    <span>Borradores</span>
                    <strong>{draftNewsCount}</strong>
                  </div>
                  <div>
                    <span>Total</span>
                    <strong>{news.length}</strong>
                  </div>
                </div>
                {status && <p className="status">{status}</p>}
              </section>

              <section className="card news-panel">
                <div className="card-header">
                  <div>
                    <h2>Noticias</h2>
                    <p>
                      Gestiona lo que verán los estudiantes dentro de la app.
                    </p>
                  </div>
                  <select
                    value={newsFilter}
                    onChange={(e) =>
                      setNewsFilter(
                        e.target.value as "all" | "published" | "drafts",
                      )
                    }
                  >
                    <option value="all">Todas</option>
                    <option value="published">Publicadas</option>
                    <option value="drafts">Borradores</option>
                  </select>
                </div>
                <div className="news-layout">
                  <section className="card">
                    <h3>{editingNewsId ? "Editar noticia" : "Nueva noticia"}</h3>
                    <form
                      className="form news-form-grid"
                      onSubmit={handleNewsSubmit}
                    >
                      <label>
                        Título
                        <input
                          value={newsForm.title}
                          onChange={(e) =>
                            setNewsForm((prev) => ({
                              ...prev,
                              title: e.target.value,
                            }))
                          }
                          required
                        />
                      </label>
                      <label>
                        Subtítulo
                        <input
                          value={newsForm.subtitle}
                          onChange={(e) =>
                            setNewsForm((prev) => ({
                              ...prev,
                              subtitle: e.target.value,
                            }))
                          }
                        />
                      </label>
                      <label>
                        Categoría
                        <input
                          value={newsForm.category}
                          onChange={(e) =>
                            setNewsForm((prev) => ({
                              ...prev,
                              category: e.target.value,
                            }))
                          }
                        />
                      </label>
                      <label>
                        Etiqueta
                        <input
                          value={newsForm.tag}
                          onChange={(e) =>
                            setNewsForm((prev) => ({
                              ...prev,
                              tag: e.target.value,
                            }))
                          }
                        />
                      </label>
                      <label>
                        Imagen miniatura
                        <input
                          value={newsForm.thumbnailUrl}
                          onChange={(e) =>
                            setNewsForm((prev) => ({
                              ...prev,
                              thumbnailUrl: e.target.value,
                            }))
                          }
                        />
                      </label>
                      <label>
                        Imagen principal
                        <input
                          value={newsForm.heroImageUrl}
                          onChange={(e) =>
                            setNewsForm((prev) => ({
                              ...prev,
                              heroImageUrl: e.target.value,
                            }))
                          }
                        />
                      </label>
                      <label>
                        Imagen secundaria
                        <input
                          value={newsForm.imageUrl}
                          onChange={(e) =>
                            setNewsForm((prev) => ({
                              ...prev,
                              imageUrl: e.target.value,
                            }))
                          }
                        />
                      </label>
                      <label>
                        Enlace (CTA)
                        <input
                          value={newsForm.ctaUrl}
                          onChange={(e) =>
                            setNewsForm((prev) => ({
                              ...prev,
                              ctaUrl: e.target.value,
                            }))
                          }
                        />
                      </label>
                      <label>
                        Programar publicación
                        <input
                          type="datetime-local"
                          value={newsForm.publishAt}
                          onChange={(e) =>
                            setNewsForm((prev) => ({
                              ...prev,
                              publishAt: e.target.value,
                            }))
                          }
                        />
                      </label>
                      <label className="news-body-field">
                        Contenido
                        <textarea
                          value={newsForm.body}
                          onChange={(e) =>
                            setNewsForm((prev) => ({
                              ...prev,
                              body: e.target.value,
                            }))
                          }
                          rows={6}
                          required
                        />
                      </label>
                      <div className="form-actions">
                        {editingNewsId && (
                          <button
                            type="button"
                            className="outline"
                            onClick={cancelNewsEdit}
                          >
                            Cancelar edición
                          </button>
                        )}
                        <button type="submit" disabled={loading}>
                          {editingNewsId ? "Actualizar" : "Guardar borrador"}
                        </button>
                      </div>
                    </form>
                  </section>

                  <section className="card">
                    <h3>Listado de noticias</h3>
                    <div className="news-list">
                      {filteredNews.length === 0 ? (
                        <p className="empty">No hay noticias registradas.</p>
                      ) : (
                        <table>
                          <thead>
                            <tr>
                              <th>Título</th>
                              <th>Categoría</th>
                              <th>Estado</th>
                              <th>Actualizado</th>
                              <th>Acciones</th>
                            </tr>
                          </thead>
                          <tbody>
                            {filteredNews.map((article) => (
                              <tr key={article.id}>
                                <td>
                                  <div className="news-title-cell">
                                    {(article.thumbnail_url ||
                                      article.image_url) && (
                                      <img
                                        src={
                                          article.thumbnail_url ??
                                          article.image_url ??
                                          ""
                                        }
                                        alt={article.title}
                                        className="news-thumb"
                                      />
                                    )}
                                    <div>
                                      <strong>{article.title}</strong>
                                      <p className="muted">
                                        {article.subtitle ??
                                          article.tag ??
                                          article.category}
                                      </p>
                                    </div>
                                  </div>
                                </td>
                                <td>{article.category}</td>
                                <td>
                                  <span
                                    className={`badge ${article.published ? "badge--green" : "badge--ghost"}`}
                                  >
                                    {article.published ? "Publicado" : "Borrador"}
                                  </span>
                                </td>
                                <td>
                                  {new Date(article.updated_at).toLocaleString()}
                                </td>
                                <td>
                                  <div className="actions">
                                    <button onClick={() => handleEditNews(article)}>
                                      Editar
                                    </button>
                                    <button
                                      className="outline"
                                      onClick={() => handlePublishToggle(article)}
                                    >
                                      {article.published
                                        ? "Mover a borrador"
                                        : "Publicar"}
                                    </button>
                                    <button
                                      className="outline"
                                      onClick={() => handleDeleteNews(article.id)}
                                    >
                                      Eliminar
                                    </button>
                                  </div>
                                </td>
                              </tr>
                            ))}
                          </tbody>
                        </table>
                      )}
                    </div>
                  </section>
                </div>
              </section>
            </>
          ) : isMarketManager ? (
            <>
              <section className="card overview">
                <div>
                  <p className="badge badge--green">Sesión activa</p>
                  <h2>{profile?.full_name ?? profile?.email}</h2>
                  <p>Marketplace admin</p>
                </div>
                <div className="overview-actions">
                  <button onClick={refreshAll}>Refrescar datos</button>
                  <button className="outline" onClick={logout}>
                    Cerrar sesión
                  </button>
                </div>
                <div className="overview-stats">
                  <div>
                    <span>Tiendas</span>
                    <strong>{marketplaces.length}</strong>
                  </div>
                  <div>
                    <span>Lugares</span>
                    <strong>{generalSpots.length}</strong>
                  </div>
                  <div>
                    <span>Eventos</span>
                    <strong>{mapEvents.length}</strong>
                  </div>
                </div>
                {status && <p className="status">{status}</p>}
              </section>

              <section className="card map-panel">
                <div className="card-header">
                  <div>
                    <h2>Registrar marketplace</h2>
                    <p>
                      Define la ficha con sus datos y ubicación. Selecciona el{" "}
                      <strong>Tipo</strong>: <em>store</em> o <em>service</em>{" "}
                      para marketplaces con catálogo o <em>spot</em> para lugares
                      institucionales sin productos.
                    </p>
                  </div>
                </div>
                <form className="form grid-2" onSubmit={handlePlaceSubmit}>
                  <label>
                    Nombre
                    <input
                      value={placeForm.name}
                      onChange={(e) =>
                        setPlaceForm((prev) => ({
                          ...prev,
                          name: e.target.value,
                        }))
                      }
                      required
                    />
                  </label>
                  <label>
                    Categoría
                    <select
                      value={placeForm.category}
                      onChange={(e) =>
                        setPlaceForm((prev) => ({
                          ...prev,
                          category: e.target.value,
                        }))
                      }
                    >
                      {mapCatalog?.place_categories.map((cat) => (
                        <option key={cat} value={cat}>
                          {cat}
                        </option>
                      )) || <option value="Comida">Comida</option>}
                    </select>
                  </label>
                  <label>
                    Tipo
                    <select
                      value={placeForm.kind}
                      onChange={(e) =>
                        setPlaceForm((prev) => ({
                          ...prev,
                          kind: e.target.value,
                        }))
                      }
                    >
                      {mapCatalog?.place_types.map((kind) => (
                        <option key={kind} value={kind}>
                          {kind}
                        </option>
                      )) || <option value="store">store</option>}
                    </select>
                  </label>
                  <label>
                    Etiquetas (coma)
                    <input
                      value={placeForm.tags}
                      onChange={(e) =>
                        setPlaceForm((prev) => ({
                          ...prev,
                          tags: e.target.value,
                        }))
                      }
                    />
                  </label>
                  <label className="col-span-2">
                    Descripción
                    <textarea
                      value={placeForm.description}
                      onChange={(e) =>
                        setPlaceForm((prev) => ({
                          ...prev,
                          description: e.target.value,
                        }))
                      }
                      rows={3}
                    />
                  </label>
                  <label>
                    Imagen miniatura (URL)
                    <input
                      value={placeForm.thumbnailUrl}
                      onChange={(e) =>
                        setPlaceForm((prev) => ({
                          ...prev,
                          thumbnailUrl: e.target.value,
                        }))
                      }
                    />
                  </label>
                  <label>
                    Imagen destacada (URL)
                    <input
                      value={placeForm.heroImageUrl}
                      onChange={(e) =>
                        setPlaceForm((prev) => ({
                          ...prev,
                          heroImageUrl: e.target.value,
                        }))
                      }
                    />
                  </label>
                  <label>
                    Latitud
                    <input
                      value={placeForm.lat}
                      onChange={(e) =>
                        setPlaceForm((prev) => ({
                          ...prev,
                          lat: e.target.value,
                        }))
                      }
                    />
                  </label>
                  <label>
                    Longitud
                    <input
                      value={placeForm.lng}
                      onChange={(e) =>
                        setPlaceForm((prev) => ({
                          ...prev,
                          lng: e.target.value,
                        }))
                      }
                    />
                  </label>
                  <label>
                    Teléfono
                    <input
                      value={placeForm.phone}
                      onChange={(e) =>
                        setPlaceForm((prev) => ({
                          ...prev,
                          phone: e.target.value,
                        }))
                      }
                    />
                  </label>
                  <label>
                    WhatsApp
                    <input
                      value={placeForm.whatsapp}
                      onChange={(e) =>
                        setPlaceForm((prev) => ({
                          ...prev,
                          whatsapp: e.target.value,
                        }))
                      }
                    />
                  </label>
                  <label>
                    Instagram
                    <input
                      value={placeForm.instagram}
                      onChange={(e) =>
                        setPlaceForm((prev) => ({
                          ...prev,
                          instagram: e.target.value,
                        }))
                      }
                    />
                  </label>
                  <label>
                    Email
                    <input
                      value={placeForm.email}
                      onChange={(e) =>
                        setPlaceForm((prev) => ({
                          ...prev,
                          email: e.target.value,
                        }))
                      }
                    />
                  </label>
                  <div className="form-actions col-span-2">
                    <button type="submit" disabled={loading}>
                      Guardar marketplace
                    </button>
                  </div>
                </form>
              </section>

              <section className="card map-panel">
                <div className="card-header">
                  <div>
                    <h2>Tiendas registradas</h2>
                    <p>Gestiona los pickers visibles en el mapa.</p>
                  </div>
                </div>
                <div className="table-scroll">
                  {marketplaces.length === 0 ? (
                    <p className="empty">Aún no hay marketplaces.</p>
                  ) : (
                    <table>
                      <thead>
                        <tr>
                          <th>Nombre</th>
                          <th>Categoría</th>
                          <th>Estado</th>
                          <th>Acciones</th>
                        </tr>
                      </thead>
                      <tbody>
                        {marketplaces.map((place) => (
                          <tr key={place.id}>
                            <td>
                              <strong>{place.name}</strong>
                              <p className="muted">
                                {place.description ?? place.category}
                              </p>
                            </td>
                            <td>{place.category}</td>
                            <td>
                              <span
                                className={`badge ${place.status === "active" ? "badge--green" : "badge--ghost"}`}
                              >
                                {place.status}
                              </span>
                            </td>
                            <td className="actions">
                              <button
                                type="button"
                                onClick={() =>
                                  setSelectedPlaceForProducts(place)
                                }
                              >
                                Productos
                              </button>
                              <button
                                type="button"
                                className="outline"
                                onClick={() => handleDeletePlace(place.id)}
                              >
                                Eliminar
                              </button>
                            </td>
                          </tr>
                        ))}
                      </tbody>
                    </table>
                  )}
                </div>
              </section>

              {selectedPlaceForProducts && (
                <section className="card map-panel">
                  <div className="card-header">
                    <div>
                      <h2>Productos de {selectedPlaceForProducts.name}</h2>
                      <p>
                        Usa este catálogo para compartir imágenes, precios y un
                        enlace de contacto (WhatsApp, formulario, etc.).
                      </p>
                    </div>
                    <button
                      type="button"
                      className="outline"
                      onClick={() => setSelectedPlaceForProducts(null)}
                    >
                      Cerrar
                    </button>
                  </div>
                  <div className="table-scroll">
                    {placeProducts.length === 0 ? (
                      <p className="empty">Sin productos registrados.</p>
                    ) : (
                      <table>
                        <thead>
                          <tr>
                            <th>Nombre</th>
                            <th>Precio</th>
                            <th>CTA</th>
                            <th>Acciones</th>
                          </tr>
                        </thead>
                        <tbody>
                          {placeProducts.map((product) => (
                            <tr key={product.id}>
                              <td>
                                <strong>{product.name}</strong>
                                <p className="muted">
                                  {product.description ?? "—"}
                                </p>
                              </td>
                              <td>
                                {product.price
                                  ? `$${product.price.toFixed(0)}`
                                  : "—"}
                              </td>
                              <td>{product.cta_url ?? "—"}</td>
                              <td>
                                <button
                                  type="button"
                                  className="outline"
                                  onClick={() =>
                                    handleDeleteProduct(product.id)
                                  }
                                >
                                  Eliminar
                                </button>
                              </td>
                            </tr>
                          ))}
                        </tbody>
                      </table>
                    )}
                  </div>
                  <form className="form grid-2" onSubmit={handleProductSubmit}>
                    <label>
                      Nombre
                      <input
                        value={productForm.name}
                        onChange={(e) =>
                          setProductForm((prev) => ({
                            ...prev,
                            name: e.target.value,
                          }))
                        }
                        required
                      />
                    </label>
                    <label>
                      Precio
                      <input
                        value={productForm.price}
                        onChange={(e) =>
                          setProductForm((prev) => ({
                            ...prev,
                            price: e.target.value,
                          }))
                        }
                      />
                    </label>
                    <label className="col-span-2">
                      Descripción
                      <textarea
                        value={productForm.description}
                        onChange={(e) =>
                          setProductForm((prev) => ({
                            ...prev,
                            description: e.target.value,
                          }))
                        }
                        rows={2}
                      />
                    </label>
                    <label>
                      Imagen (URL)
                      <input
                        value={productForm.imageUrl}
                        onChange={(e) =>
                          setProductForm((prev) => ({
                            ...prev,
                            imageUrl: e.target.value,
                          }))
                        }
                      />
                    </label>
                    <label>
                      Enlace de contacto
                      <input
                        value={productForm.ctaUrl}
                        onChange={(e) =>
                          setProductForm((prev) => ({
                            ...prev,
                            ctaUrl: e.target.value,
                          }))
                        }
                      />
                    </label>
                    <div className="form-actions col-span-2">
                      <button type="submit" disabled={loading}>
                        Agregar producto
                      </button>
                    </div>
                  </form>
                </section>
              )}

              <section className="card map-panel">
                <div className="card-header">
                  <div>
                    <h2>Eventos en el mapa</h2>
                    <p>Planea actividades con fecha de expiración.</p>
                  </div>
                </div>
                <div className="table-scroll">
                  {mapEvents.length === 0 ? (
                    <p className="empty">No hay eventos.</p>
                  ) : (
                    <table>
                      <thead>
                        <tr>
                          <th>Título</th>
                          <th>Categoría</th>
                          <th>Horario</th>
                          <th>Acciones</th>
                        </tr>
                      </thead>
                      <tbody>
                        {mapEvents.map((event) => (
                          <tr key={event.id}>
                            <td>{event.title}</td>
                            <td>{event.category}</td>
                            <td>
                              {new Date(event.start_at).toLocaleString()} <br />{" "}
                              {new Date(event.end_at).toLocaleString()}
                            </td>
                            <td>
                              <button
                                type="button"
                                className="outline"
                                onClick={() => handleDeleteEvent(event.id)}
                              >
                                Eliminar
                              </button>
                            </td>
                          </tr>
                        ))}
                      </tbody>
                    </table>
                  )}
                </div>
                <form className="form grid-2" onSubmit={handleEventSubmit}>
                  <label>
                    Título
                    <input
                      value={eventForm.title}
                      onChange={(e) =>
                        setEventForm((prev) => ({
                          ...prev,
                          title: e.target.value,
                        }))
                      }
                      required
                    />
                  </label>
                  <label>
                    Categoría
                    <select
                      value={eventForm.category}
                      onChange={(e) =>
                        setEventForm((prev) => ({
                          ...prev,
                          category: e.target.value,
                        }))
                      }
                    >
                      {mapCatalog?.event_categories.map((cat) => (
                        <option key={cat} value={cat}>
                          {cat}
                        </option>
                      )) || <option value="Cultural">Cultural</option>}
                    </select>
                  </label>
                  <label>
                    Subtítulo
                    <input
                      value={eventForm.subtitle}
                      onChange={(e) =>
                        setEventForm((prev) => ({
                          ...prev,
                          subtitle: e.target.value,
                        }))
                      }
                    />
                  </label>
                  <label>
                    Marketplace asociado
                    <select
                      value={eventForm.placeId}
                      onChange={(e) =>
                        setEventForm((prev) => ({
                          ...prev,
                          placeId: e.target.value,
                        }))
                      }
                    >
                      <option value="">General</option>
                      {mapPlaces.map((place) => (
                        <option key={place.id} value={place.id}>
                          {place.name}
                        </option>
                      ))}
                    </select>
                  </label>
                  <label className="col-span-2">
                    Descripción
                    <textarea
                      value={eventForm.description}
                      onChange={(e) =>
                        setEventForm((prev) => ({
                          ...prev,
                          description: e.target.value,
                        }))
                      }
                      rows={2}
                    />
                  </label>
                  <label>
                    Inicio
                    <input
                      type="datetime-local"
                      value={eventForm.startAt}
                      onChange={(e) =>
                        setEventForm((prev) => ({
                          ...prev,
                          startAt: e.target.value,
                        }))
                      }
                      required
                    />
                  </label>
                  <label>
                    Fin
                    <input
                      type="datetime-local"
                      value={eventForm.endAt}
                      onChange={(e) =>
                        setEventForm((prev) => ({
                          ...prev,
                          endAt: e.target.value,
                        }))
                      }
                      required
                    />
                  </label>
                  <label>
                    Banner (URL)
                    <input
                      value={eventForm.bannerUrl}
                      onChange={(e) =>
                        setEventForm((prev) => ({
                          ...prev,
                          bannerUrl: e.target.value,
                        }))
                      }
                    />
                  </label>
                  <label>
                    WhatsApp
                    <input
                      value={eventForm.whatsapp}
                      onChange={(e) =>
                        setEventForm((prev) => ({
                          ...prev,
                          whatsapp: e.target.value,
                        }))
                      }
                    />
                  </label>
                  <label>
                    Link externo
                    <input
                      value={eventForm.link}
                      onChange={(e) =>
                        setEventForm((prev) => ({
                          ...prev,
                          link: e.target.value,
                        }))
                      }
                    />
                  </label>
                  <label>
                    Latitud
                    <input
                      value={eventForm.lat}
                      onChange={(e) =>
                        setEventForm((prev) => ({
                          ...prev,
                          lat: e.target.value,
                        }))
                      }
                    />
                  </label>
                  <label>
                    Longitud
                    <input
                      value={eventForm.lng}
                      onChange={(e) =>
                        setEventForm((prev) => ({
                          ...prev,
                          lng: e.target.value,
                        }))
                      }
                    />
                  </label>
                  <div className="form-actions col-span-2">
                    <button type="submit" disabled={loading}>
                      Crear evento
                    </button>
                  </div>
                </form>
              </section>

              <section className="card map-panel">
                <div className="card-header">
                  <div>
                    <h2>Lugares generales</h2>
                    <p>
                      Estos puntos usan el tipo <strong>spot</strong>. Son
                      visibles en el mapa para toda la comunidad, pero no tienen
                      listado de productos.
                    </p>
                  </div>
                </div>
                <div className="table-scroll">
                  {generalSpots.length === 0 ? (
                    <p className="empty">
                      No hay lugares registrados. Usa el formulario de
                      marketplaces seleccionando tipo <em>spot</em>.
                    </p>
                  ) : (
                    <table>
                      <thead>
                        <tr>
                          <th>Nombre</th>
                          <th>Categoría</th>
                          <th>Ubicación</th>
                          <th>Acciones</th>
                        </tr>
                      </thead>
                      <tbody>
                        {generalSpots.map((place) => (
                          <tr key={place.id}>
                            <td>{place.name}</td>
                            <td>{place.category}</td>
                            <td>
                              {typeof place.location?.address === "string"
                                ? (place.location?.address as string)
                                : `${place.location?.lat ?? "?"}, ${place.location?.lng ?? "?"}`}
                            </td>
                            <td>
                              <button
                                type="button"
                                className="outline"
                                onClick={() => handleDeletePlace(place.id)}
                              >
                                Eliminar
                              </button>
                            </td>
                          </tr>
                        ))}
                      </tbody>
                    </table>
                  )}
                </div>
              </section>
            </>
          ) : (
            <>
              <div className="two-col">
                <div className="topbar card compact full-row">
                  <div className="meta">
                    <p className="badge badge--green">Sesión activa</p>
                    <h2>{profile?.full_name ?? profile?.email}</h2>
                    <p>{profile?.role === "superuser" ? "Superusuario" : "Professor"}</p>
                  </div>
                  <div className="topbar-stats">
                    <div className="stat">
                      <span>Preguntas</span>
                      <strong>{questions.length}</strong>
                    </div>
                    <div className="stat">
                      <span>Globales</span>
                      <strong>{questionCountByScope.global}</strong>
                    </div>
                    <div className="stat">
                      <span>Asignadas</span>
                      <strong>{questionCountByScope.targeted}</strong>
                    </div>
                    {status && <p className="status">{status}</p>}
                  </div>
                  <div className="topbar-actions">
                    <button onClick={refreshAll}>Refrescar datos</button>
                    <button className="outline" onClick={logout}>
                      Cerrar sesión
                    </button>
                  </div>
                </div>

                <div className="stacked">
                  <section className="card groups-panel compact">
                    <div className="card-header">
                      <div>
                        <h2>Mis grupos</h2>
                        <p>Gestiona los equipos y comparte invitaciones.</p>
                      </div>
                    </div>
                    <div className="group-search">
                      <input
                        type="search"
                        placeholder="Buscar por nombre, materia o propietario"
                        value={groupQuery}
                        onChange={(e) => setGroupQuery(e.target.value)}
                      />
                    </div>
                    <div className="groups-list">
                      {filteredGroups.length === 0 && (
                        <p className="empty">Aún no has creado grupos.</p>
                      )}
                      {filteredGroups.map((group) => (
                        <button
                          key={group.id}
                          type="button"
                          className={`group-row ${selectedGroup?.id === group.id ? "active" : ""}`}
                          onClick={() => selectGroup(group.id)}
                        >
                          <div className="group-row-title">
                            <strong>{group.name}</strong>
                            <span className="muted">
                              {group.subject || group.owner_name || "Sin materia"}
                            </span>
                          </div>
                          <span className="group-count badge badge--ghost">
                            {group.student_count} {group.student_count === 1 ? "estudiante" : "estudiantes"}
                          </span>
                        </button>
                      ))}
                    </div>
                    {selectedGroup && (
                      <details className="accordion">
                        <summary>Invitaciones y enlaces</summary>
                        <div className="group-meta">
                          <p>
                            <strong>Estudiantes:</strong> {selectedGroup.student_count}
                          </p>
                          <p>
                            <strong>Propietario:</strong> {selectedGroup.owner_email}
                          </p>
                        </div>
                        <div className="invite-actions">
                          <button onClick={handleGenerateInvite}>Nuevo enlace</button>
                        </div>
                        <div className="invite-links">
                          {selectedGroup.invite_code && (
                            <p>
                              <strong>Código:</strong> {selectedGroup.invite_code}
                            </p>
                          )}
                          {selectedGroup.web_join && (
                            <p className="link-row">
                              <strong>Link:</strong>
                              <a
                                href={selectedGroup.web_join}
                                target="_blank"
                                rel="noreferrer"
                              >
                                {selectedGroup.web_join}
                              </a>
                            </p>
                          )}
                          {selectedGroup.deep_link && (
                            <p>
                              <strong>Deep link:</strong> {selectedGroup.deep_link}
                            </p>
                          )}
                        </div>
                        {qrPreview && (
                          <div className="qr-box">
                            <img src={qrPreview} alt="QR de invitación" />
                            <span>Comparte este QR para que los estudiantes se unan.</span>
                          </div>
                        )}
                      </details>
                    )}
                    <details className="accordion">
                      <summary>Crear grupo</summary>
                      <form className="group-form" onSubmit={handleCreateGroup}>
                        <input
                          placeholder="Nombre"
                          value={groupForm.name}
                          onChange={(e) =>
                            setGroupForm((prev) => ({
                              ...prev,
                              name: e.target.value,
                            }))
                          }
                          required
                        />
                        <input
                          placeholder="Materia"
                          value={groupForm.subject}
                          onChange={(e) =>
                            setGroupForm((prev) => ({
                              ...prev,
                              subject: e.target.value,
                            }))
                          }
                        />
                        <button type="submit">Guardar</button>
                      </form>
                    </details>
                  </section>
                  {selectedGroup && (
                    <section className="card group-detail compact">
                      <div className="card-header">
                        <div>
                          <h2>{selectedGroup.name}</h2>
                          <p>{selectedGroup.subject || "Sin materia asignada"}</p>
                        </div>
                      </div>
                      <div className="group-meta">
                        <p>
                          <strong>Estudiantes:</strong> {selectedGroup.student_count}
                        </p>
                      </div>
                      <div className="group-questions">
                        <h3>Preguntas asignadas</h3>
                        {selectedGroup.questions.length === 0 ? (
                          <p className="empty">
                            Aún no hay preguntas destinadas a este grupo.
                          </p>
                        ) : (
                          <ul>
                            {selectedGroup.questions.map((question) => (
                              <li key={question.id}>
                                <strong>{question.title}</strong>
                                <span>{question.category}</span>
                              </li>
                            ))}
                          </ul>
                        )}
                      </div>
                    </section>
                  )}
                </div>

                <div className="stacked">
                  <section className="card questions-panel compact">
                    <div className="card-header">
                      <div>
                        <h2>Preguntas</h2>
                        <p>Controla qué grupos las pueden ver.</p>
                      </div>
                    </div>
                    <div className="questions-layout">
                      <section className="card">
                        <h3>Listado de preguntas</h3>
                        <div className="questions-table table-scroll">
                          {questions.length === 0 ? (
                            <p className="empty">No hay preguntas registradas.</p>
                          ) : (
                            <table>
                              <thead>
                                <tr>
                                  <th>Título</th>
                                  <th>Categoría</th>
                                  <th>Grupos</th>
                                  <th>Acciones</th>
                                </tr>
                              </thead>
                              <tbody>
                                {questions.map((question) => (
                                  <tr key={question.id}>
                                    <td>
                                      <strong>{question.title}</strong>
                                      <p className="muted">
                                        {question.body.slice(0, 80)}
                                        {question.body.length > 80 ? "…" : ""}
                                      </p>
                                    </td>
                                    <td>{question.category}</td>
                                    <td>
                                      {question.groups.length === 0 ? (
                                        <span className="badge badge--ghost">Global</span>
                                      ) : (
                                        <div className="tag-list">
                                          {question.groups.map((group) => (
                                            <span
                                              key={group.id}
                                              className="badge badge--ghost"
                                            >
                                              {group.name}
                                            </span>
                                          ))}
                                        </div>
                                      )}
                                    </td>
                                    <td>
                                      {selectedGroup ? (
                                        question.groups.some(
                                          (group) => group.id === selectedGroup.id,
                                        ) ? (
                                          <button
                                            className="outline"
                                            onClick={() =>
                                              toggleAssignment(question, false)
                                            }
                                          >
                                            Quitar de {selectedGroup.name}
                                          </button>
                                        ) : (
                                          <button
                                            onClick={() =>
                                              toggleAssignment(question, true)
                                            }
                                          >
                                            Asignar a {selectedGroup.name}
                                          </button>
                                        )
                                      ) : (
                                        <span className="muted">Selecciona un grupo</span>
                                      )}
                                    </td>
                                  </tr>
                                ))}
                              </tbody>
                            </table>
                          )}
                        </div>
                      </section>

                      <section className="card">
                        <h3>Crear nueva pregunta</h3>
                        <details className="accordion">
                          <summary>Formulario</summary>
                          <form
                            className="question-form"
                            onSubmit={handleQuestionCreate}
                          >
                            <div className="form-grid">
                              <div className="inline-field">
                                <label>
                                  Título
                                  <input
                                    placeholder="Ej: Quiz #1 - Variables"
                                    value={questionForm.title}
                                    onChange={(e) =>
                                      setQuestionForm((prev) => ({
                                        ...prev,
                                        title: e.target.value,
                                      }))
                                    }
                                    required
                                  />
                                </label>
                                <small>Nombre corto y claro.</small>
                              </div>
                              <div className="inline-field">
                                <label>
                                  Categoría
                                  <input
                                    placeholder="General"
                                    value={questionForm.category}
                                    onChange={(e) =>
                                      setQuestionForm((prev) => ({
                                        ...prev,
                                        category: e.target.value,
                                      }))
                                    }
                                  />
                                </label>
                                <small>Organiza por tema o clase.</small>
                              </div>
                              <div className="inline-field">
                                <label>
                                  Créditos
                                  <input
                                    type="number"
                                    value={questionForm.rewardCredits}
                                    onChange={(e) =>
                                      setQuestionForm((prev) => ({
                                        ...prev,
                                        rewardCredits: Number(e.target.value),
                                      }))
                                    }
                                  />
                                </label>
                                <small>Puntos académicos.</small>
                              </div>
                              <div className="inline-field">
                                <label>
                                  Coins
                                  <input
                                    type="number"
                                    value={questionForm.rewardCoins}
                                    onChange={(e) =>
                                      setQuestionForm((prev) => ({
                                        ...prev,
                                        rewardCoins: Number(e.target.value),
                                      }))
                                    }
                                  />
                                </label>
                                <small>Recompensa en coins.</small>
                              </div>
                            </div>

                            <div className="inline-field">
                              <label>
                                Descripción
                                <textarea
                                  placeholder="Detalle la pregunta o consigna..."
                                  value={questionForm.body}
                                  onChange={(e) =>
                                    setQuestionForm((prev) => ({
                                      ...prev,
                                      body: e.target.value,
                                    }))
                                  }
                                  rows={3}
                                  required
                                />
                              </label>
                              <small>Incluye el contexto o instrucciones.</small>
                            </div>

                            <div className="inline-field">
                              <p>Asignar a grupos</p>
                              {groups.length === 0 ? (
                                <p className="muted">
                                  Crea un grupo antes de registrar preguntas.
                                </p>
                              ) : (
                                <div className="checkbox-grid">
                                  {groups.map((group) => (
                                    <label key={group.id} className="checkbox-row">
                                      <input
                                        type="checkbox"
                                        checked={questionForm.groupIds.includes(group.id)}
                                        onChange={() => toggleQuestionGroup(group.id)}
                                      />
                                      <span>{group.name}</span>
                                    </label>
                                  ))}
                                </div>
                              )}
                            </div>

                            <div className="inline-field pill-toggle">
                              <label className="pill active">
                                <input
                                  type="checkbox"
                                  checked={questionForm.isGlobal}
                                  onChange={(e) =>
                                    setQuestionForm((prev) => ({
                                      ...prev,
                                      isGlobal: e.target.checked,
                                    }))
                                  }
                                />
                                Global (visible para todos)
                              </label>
                            </div>

                            <div className="form-actions">
                              <button type="submit" disabled={loading}>
                                Guardar pregunta
                              </button>
                            </div>
                          </form>
                        </details>
                      </section>
                    </div>
                  </section>

                  <section className="card responses-panel compact">
                    <details className="accordion">
                      <summary>Sesión de respuestas</summary>
                      <div className="card-header">
                        <div>
                          <p className="muted">
                            {selectedGroup
                              ? `Filtrando por ${selectedGroup.name}`
                              : "Mostrando todas las respuestas recientes."}
                          </p>
                        </div>
                        <button
                          onClick={() => fetchResponses(selectedGroup?.id ?? null)}
                          disabled={responsesLoading}
                        >
                          {responsesLoading ? "Actualizando…" : "Actualizar"}
                        </button>
                      </div>
                      {responses.length === 0 ? (
                        <p className="empty">Aún no hay respuestas registradas.</p>
                      ) : (
                        <div className="questions-table table-scroll">
                          <table>
                            <thead>
                              <tr>
                                <th>Pregunta</th>
                                <th>Estudiante</th>
                                <th>Alcance</th>
                                <th>Créditos</th>
                                <th>Coins</th>
                                <th>Respuesta</th>
                              </tr>
                            </thead>
                            <tbody>
                              {responses.map((item) => {
                                const answeredAt = new Date(
                                  item.created_at,
                                ).toLocaleString();
                                const answerText = formatAnswer(item.answer);
                                return (
                                  <tr key={item.id}>
                                    <td>
                                      <strong>{item.question_title}</strong>
                                      <p className="muted">{answeredAt}</p>
                                    </td>
                                    <td>
                                      <strong>
                                        {item.student_name ?? "Sin nombre"}
                                      </strong>
                                      <p className="muted">{item.student_email}</p>
                                    </td>
                                    <td>
                                      {item.is_global ? (
                                        <span className="badge badge--ghost">
                                          Global
                                        </span>
                                      ) : (
                                        <div className="tag-list">
                                          {item.groups.map((group) => (
                                            <span
                                              key={group.id}
                                              className="badge badge--ghost"
                                            >
                                              {group.name}
                                            </span>
                                          ))}
                                        </div>
                                      )}
                                    </td>
                                    <td>{item.credits_awarded}</td>
                                    <td>{item.coins_awarded}</td>
                                    <td>
                                      <span className="muted">{answerText}</span>
                                    </td>
                                  </tr>
                                );
                              })}
                            </tbody>
                          </table>
                        </div>
                      )}
                    </details>
                  </section>
                </div>
              </div>
            </>
          )}
        </div>
      )}
      </main>
    </MainLayout>
  );
}

export default App;
