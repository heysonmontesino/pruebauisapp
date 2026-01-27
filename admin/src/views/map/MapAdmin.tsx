import {
  type FormEvent,
  type Dispatch,
  type SetStateAction,
  useMemo,
  useState,
} from "react";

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
  tags?: string[];
  status: string;
  is_public: boolean;
  is_verified: boolean;
  created_at: string;
};

type MapProduct = {
  id: string;
  name: string;
  description?: string | null;
  price?: number | null;
  image_url?: string | null;
  cta_url?: string | null;
};

type MapEventItem = {
  id: string;
  title: string;
  subtitle?: string | null;
  description?: string | null;
  category: string;
  start_at: string;
  end_at: string;
};

type MapCatalog = {
  place_types?: string[];
  place_categories?: string[];
  event_categories?: string[];
};

type MapAdminProps = {
  profile: { full_name?: string | null; email: string } | null;
  status?: string | null;
  loading: boolean;
  refreshAll: () => void;
  logout: () => void;
  mapCatalog: MapCatalog | null;
  placeForm: any;
  setPlaceForm: (updater: (prev: any) => any) => void;
  handlePlaceSubmit: (e: FormEvent<HTMLFormElement>) => void;
  marketplaces: MapPlace[];
  setSelectedPlaceForProducts: Dispatch<SetStateAction<MapPlace | null>>;
  handleDeletePlace: (id: string) => void;
  selectedPlaceForProducts: MapPlace | null;
  placeProducts: MapProduct[];
  handleDeleteProduct: (id: string) => void;
  productForm: any;
  setProductForm: (updater: (prev: any) => any) => void;
  handleProductSubmit: (e: FormEvent<HTMLFormElement>) => void;
  mapEvents: MapEventItem[];
  handleDeleteEvent: (id: string) => void;
  eventForm: any;
  setEventForm: (updater: (prev: any) => any) => void;
  handleEventSubmit: (e: FormEvent<HTMLFormElement>) => void;
  generalSpots: MapPlace[];
};

export default function MapAdmin({
  profile,
  status,
  loading,
  refreshAll,
  logout,
  mapCatalog,
  placeForm,
  setPlaceForm,
  handlePlaceSubmit,
  marketplaces,
  setSelectedPlaceForProducts,
  handleDeletePlace,
  selectedPlaceForProducts,
  placeProducts,
  handleDeleteProduct,
  productForm,
  setProductForm,
  handleProductSubmit,
  mapEvents,
  handleDeleteEvent,
  eventForm,
  setEventForm,
  handleEventSubmit,
  generalSpots,
}: MapAdminProps) {
  const [placeQuery, setPlaceQuery] = useState("");
  const filteredMarketplaces = useMemo(() => {
    const q = placeQuery.trim().toLowerCase();
    if (!q) return marketplaces;
    return marketplaces.filter(
      (m) =>
        m.name.toLowerCase().includes(q) ||
        m.category.toLowerCase().includes(q) ||
        (m.description ?? "").toLowerCase().includes(q),
    );
  }, [placeQuery, marketplaces]);
  return (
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
              <strong>Tipo</strong>: <em>store</em> o <em>service</em> para
              marketplaces con catálogo o <em>spot</em> para lugares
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
                setPlaceForm((prev: any) => ({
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
                setPlaceForm((prev: any) => ({
                  ...prev,
                  category: e.target.value,
                }))
              }
            >
              {mapCatalog?.place_categories?.map((cat) => (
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
                setPlaceForm((prev: any) => ({
                  ...prev,
                  kind: e.target.value,
                }))
              }
            >
              {mapCatalog?.place_types?.map((kind) => (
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
                setPlaceForm((prev: any) => ({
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
                setPlaceForm((prev: any) => ({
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
                setPlaceForm((prev: any) => ({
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
                setPlaceForm((prev: any) => ({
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
                setPlaceForm((prev: any) => ({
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
                setPlaceForm((prev: any) => ({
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
                setPlaceForm((prev: any) => ({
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
                setPlaceForm((prev: any) => ({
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
                setPlaceForm((prev: any) => ({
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
                setPlaceForm((prev: any) => ({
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
            <>
              <div className="map-search">
                <input
                  type="search"
                  placeholder="Buscar por nombre, categoría o descripción"
                  value={placeQuery}
                  onChange={(e) => setPlaceQuery(e.target.value)}
                />
              </div>
              <table className="table-zebra">
              <thead>
                <tr>
                  <th>Nombre</th>
                  <th>Categoría</th>
                  <th>Estado</th>
                  <th>Acciones</th>
                </tr>
              </thead>
              <tbody>
                {filteredMarketplaces.map((place) => (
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
                        onClick={() => setSelectedPlaceForProducts(place)}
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
            {filteredMarketplaces.length === 0 && (
              <p className="empty">Sin coincidencias para "{placeQuery}".</p>
            )}
            </>
          )}
        </div>
      </section>

      {selectedPlaceForProducts && (
        <section className="card map-panel">
          <div className="card-header">
            <div>
              <h2>Productos de {selectedPlaceForProducts.name}</h2>
              <p>
                Usa este catálogo para compartir imágenes, precios y un enlace de
                contacto (WhatsApp, formulario, etc.).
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
                        {product.price ? `$${product.price.toFixed(0)}` : "—"}
                      </td>
                      <td>{product.cta_url ?? "—"}</td>
                      <td>
                        <button
                          type="button"
                          className="outline"
                          onClick={() => handleDeleteProduct(product.id)}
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
                  setProductForm((prev: any) => ({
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
                  setProductForm((prev: any) => ({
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
                  setProductForm((prev: any) => ({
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
                  setProductForm((prev: any) => ({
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
                  setProductForm((prev: any) => ({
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
                      {new Date(event.start_at).toLocaleString()} <br />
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
                setEventForm((prev: any) => ({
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
                setEventForm((prev: any) => ({
                  ...prev,
                  category: e.target.value,
                }))
              }
            >
              {mapCatalog?.event_categories?.map((cat) => (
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
                setEventForm((prev: any) => ({
                  ...prev,
                  subtitle: e.target.value,
                }))
              }
            />
          </label>
          <label className="col-span-2">
            Marketplace asociado
            <select
              value={eventForm.placeId}
              onChange={(e) =>
                setEventForm((prev: any) => ({
                  ...prev,
                  placeId: e.target.value,
                }))
              }
            >
              <option value="">General</option>
              {marketplaces.map((place) => (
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
                setEventForm((prev: any) => ({
                  ...prev,
                  description: e.target.value,
                }))
              }
              rows={3}
            />
          </label>
          <label>
            Inicio
            <input
              type="datetime-local"
              value={eventForm.startAt}
              onChange={(e) =>
                setEventForm((prev: any) => ({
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
                setEventForm((prev: any) => ({
                  ...prev,
                  endAt: e.target.value,
                }))
              }
              required
            />
          </label>
          <label className="col-span-2">
            Banner (URL)
            <input
              value={eventForm.bannerUrl}
              onChange={(e) =>
                setEventForm((prev: any) => ({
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
                setEventForm((prev: any) => ({
                  ...prev,
                  whatsapp: e.target.value,
                }))
              }
            />
          </label>
          <label>
            Link externo
            <input
              value={eventForm.externalLink}
              onChange={(e) =>
                setEventForm((prev: any) => ({
                  ...prev,
                  externalLink: e.target.value,
                }))
              }
            />
          </label>
          <label>
            Latitud
            <input
              value={eventForm.lat}
              onChange={(e) =>
                setEventForm((prev: any) => ({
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
                setEventForm((prev: any) => ({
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
              Estos puntos usan el tipo <strong>spot</strong>. Son visibles en el
              mapa para toda la comunidad, pero no tienen listado de productos.
            </p>
          </div>
        </div>
        <div className="table-scroll">
          {generalSpots.length === 0 ? (
            <p className="empty">
              No hay lugares registrados. Usa el formulario de marketplaces
              seleccionando tipo <em>spot</em>.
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
  );
}

