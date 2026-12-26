{smcl}
{* *! version 3.1.0  22dic2026}{...}
{vieweralsosee "atip_reglas" "help atip_reglas"}{...}
{vieweralsosee "atip_score" "help atip_score"}{...}
{vieweralsosee "atip_volcano" "help atip_volcano"}{...}
{viewerjumpto "Sintaxis" "atip_mahal##syntax"}{...}
{viewerjumpto "Descripción" "atip_mahal##description"}{...}
{viewerjumpto "Opciones" "atip_mahal##options"}{...}
{viewerjumpto "Observaciones" "atip_mahal##remarks"}{...}
{viewerjumpto "Ejemplos" "atip_mahal##examples"}{...}
{viewerjumpto "Resultados almacenados" "atip_mahal##results"}{...}
{viewerjumpto "Métodos y fórmulas" "atip_mahal##methods"}{...}
{viewerjumpto "Referencias" "atip_mahal##references"}{...}
{viewerjumpto "Autor" "atip_mahal##author"}{...}
{title:Título}

{phang}
{bf:atip_mahal} {hline 2} Detección de atípicos multivariados con la distancia de Mahalanobis


{marker syntax}{...}
{title:Sintaxis}

{p 8 17 2}
{cmd:atip_mahal} {varlist} {ifin}{cmd:,} {opth group(varlist)} [{it:opciones}]

{synoptset 22 tabbed}{...}
{synopthdr:opciones}
{synoptline}
{syntab:Requerida}
{synopt:{opth group(varlist)}}variables numéricas que definen los grupos{p_end}

{syntab:Cálculo}
{synopt:{opt alpha(#)}}percentil de la chi-cuadrado usado como umbral; por defecto {cmd:alpha(0.995)}{p_end}
{synopt:{opt classic}}usa la covarianza clásica en lugar de la robusta (MCD){p_end}
{synopt:{opt support(#)}}fracción de observaciones del subconjunto MCD; por defecto {cmd:support(0.75)}{p_end}
{synopt:{opt nstarts(#)}}número de arranques aleatorios del MCD; por defecto {cmd:nstarts(20)}{p_end}
{synopt:{opt seed(#)}}semilla aleatoria; por defecto {cmd:seed(12345)}{p_end}

{syntab:Variables de salida}
{synopt:{opt gen(newvar)}}indicador de atípico (0/1); por defecto {cmd:MAHAL_MV}{p_end}
{synopt:{opt gendist(newvar)}}distancia al cuadrado (D2); por defecto {cmd:D2_MV}{p_end}

{syntab:Gráfico (solo con dos variables)}
{synopt:{opt graph}}dibuja los puntos y la elipse de cada grupo{p_end}
{synopt:{opt compare}}con {cmd:graph}, superpone la elipse clásica y la robusta{p_end}
{synopt:{opt log:axes}}las variables están en logaritmo natural; muestra los ejes en su valor original{p_end}
{synopt:{opt npoints(#)}}número de puntos de cada elipse; por defecto {cmd:npoints(200)}{p_end}
{synopt:{opt ti:tle(string)}}título del gráfico{p_end}
{synopt:{opt xti:tle(string)}}título del eje X{p_end}
{synopt:{opt yti:tle(string)}}título del eje Y{p_end}
{synopt:{opt xlab:el(rule)}}marcas del eje X; ver {help axis_label_options}{p_end}
{synopt:{opt ylab:el(rule)}}marcas del eje Y; ver {help axis_label_options}{p_end}
{synopt:{cmd:name(}{it:nombre}[{cmd:, replace}]{cmd:)}}nombre del gráfico en memoria{p_end}
{synopt:{opt noleg:end}}omite la leyenda{p_end}
{synoptline}
{p2colreset}{...}


{marker description}{...}
{title:Descripción}

{pstd}
{cmd:atip_mahal} calcula, dentro de cada grupo, la distancia de Mahalanobis
entre cada observación y el centro de los datos, usando dos o más variables a
la vez. Marca como atípicas las observaciones cuya distancia al cuadrado
supera el umbral.

{pstd}
Permite detectar combinaciones anómalas que no se ven al revisar cada
variable por separado; por ejemplo, una superficie y una producción normales
que juntas implican un rendimiento inusual.

{pstd}
Por defecto, el centro y la covarianza se estiman con el método robusto MCD
(Minimum Covariance Determinant), que evita que los propios atípicos
distorsionen la referencia.


{marker options}{...}
{title:Opciones}

{dlgtab:Cálculo}

{phang}
{opth group(varlist)} define los grupos. Cada observación se compara solo con
las de su grupo. Las variables deben ser numéricas.

{phang}
{opt alpha(#)} fija el umbral como percentil de una chi-cuadrado con tantos
grados de libertad como variables. Un valor más alto, como
{cmd:alpha(0.999)}, marca menos observaciones.

{phang}
{opt classic} usa la media y la covarianza de todas las observaciones del
grupo, sin protección frente a los atípicos.

{phang}
{opt support(#)} es la fracción de observaciones con la que el MCD estima la
referencia. Un valor menor resiste más atípicos, pero es menos preciso.

{phang}
{opt nstarts(#)} y {opt seed(#)} controlan la búsqueda aleatoria del
subconjunto MCD. Con la misma semilla y los mismos datos en el mismo orden,
el resultado se repite.

{dlgtab:Variables de salida}

{phang}
{opt gen(newvar)} y {opt gendist(newvar)} nombran las variables creadas. Si
ya existen, se reemplazan.

{dlgtab:Gráfico}

{phang}
{opt graph} dibuja las observaciones y una elipse por grupo. La elipse es el
límite del umbral: los puntos que quedan fuera de la elipse de su grupo son
los atípicos, y se muestran en rojo.

{phang}
{opt compare} agrega la elipse del otro método, para ver cuánto influyen los
atípicos en la covarianza clásica.

{phang}
{opt logaxes} se usa cuando las dos variables ya están en logaritmo natural.
El cálculo se hace con los logaritmos, pero el gráfico muestra los valores
originales en escala logarítmica. Las marcas de {cmd:xlabel()} e
{cmd:ylabel()} se escriben en valores originales. Activa {cmd:graph}.

{phang}
{opt nolegend} es útil al combinar varios gráficos con {helpb graph combine}.


{marker remarks}{...}
{title:Observaciones}

{pstd}
{bf:Un atípico no es necesariamente un error.} El indicador señala casos para
revisar, no para corregir ni eliminar automáticamente.

{pstd}
{bf:Un caso no marcado tampoco está necesariamente bien.} Si los datos de un
grupo son muy dispersos, un valor extremo puede quedar dentro del umbral.

{pstd}
{bf:Distribución de los datos.} El umbral supone datos aproximadamente
normales. Con variables muy asimétricas conviene usar logaritmos. Con
variables discretas de pocos valores, el resultado es menos confiable.

{pstd}
{bf:Pesos muestrales.} El comando no admite pesos ni considera el diseño
muestral.

{pstd}
{bf:Grupos sin resultado.} Si un grupo tiene muy pocas observaciones, o sus
variables son colineales, la distancia queda vacía y el comando informa
cuántas observaciones fueron afectadas.


{marker examples}{...}
{title:Ejemplos}

{pstd}Preparación{p_end}
{phang2}{cmd:. sysuse auto, clear}{p_end}

{pstd}Atípicos por peso y longitud, dentro de cada origen{p_end}
{phang2}{cmd:. atip_mahal weight length, group(foreign)}{p_end}
{phang2}{cmd:. list make weight length D2_MV if MAHAL_MV==1}{p_end}

{pstd}Con un umbral más estricto y nombres propios{p_end}
{phang2}{cmd:. atip_mahal weight length, group(foreign) alpha(0.999) gen(atipico) gendist(distancia)}{p_end}

{pstd}Con gráfico{p_end}
{phang2}{cmd:. atip_mahal weight length, group(foreign) graph}{p_end}

{pstd}Comparación de la elipse robusta y la clásica{p_end}
{phang2}{cmd:. atip_mahal weight length, group(foreign) graph compare}{p_end}

{pstd}Variables en logaritmo, con los ejes en valores originales{p_end}
{phang2}{cmd:. gen double ln_price = ln(price)}{p_end}
{phang2}{cmd:. gen double ln_weight = ln(weight)}{p_end}
{phang2}{cmd:. atip_mahal ln_price ln_weight, group(foreign) logaxes xtitle("Precio") ytitle("Peso")}{p_end}


{marker results}{...}
{title:Resultados almacenados}

{pstd}
{cmd:atip_mahal} almacena en {cmd:r()}:

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Escalares}{p_end}
{synopt:{cmd:r(n_outliers)}}número de observaciones atípicas{p_end}
{synopt:{cmd:r(threshold)}}umbral de la chi-cuadrado{p_end}
{synopt:{cmd:r(nvars)}}número de variables{p_end}
{p2colreset}{...}


{marker methods}{...}
{title:Métodos y fórmulas}

{pstd}
Para una observación {it:x} de un grupo con centro {it:m} y covarianza
{it:S}, la distancia al cuadrado es

{p 8 8 2}
D2 = (x - m)' S^(-1) (x - m)

{pstd}
La observación se marca si D2 supera el percentil {cmd:alpha()} de una
chi-cuadrado con {it:k} grados de libertad, donde {it:k} es el número de
variables.

{pstd}
El MCD busca el subconjunto de {it:h} observaciones, con {it:h} igual a
{cmd:support()} por {it:n} redondeado hacia arriba, cuya covarianza tiene el
menor determinante. Con ese subconjunto se estiman {it:m} y {it:S}. La
covarianza se multiplica por el factor de consistencia

{p 8 8 2}
c = (h/n) / F(q; k+2)

{pstd}
donde {it:q} es el percentil {it:h/n} de una chi-cuadrado con {it:k} grados
de libertad y F(.; k+2) es la distribución acumulada de una chi-cuadrado con
{it:k}+2 grados de libertad. Si ningún arranque produce una covarianza
invertible, se usa la referencia clásica.


{marker references}{...}
{title:Referencias}

{phang}
Croux, C., y G. Haesbroeck. 1999. Influence function and efficiency of the
minimum covariance determinant scatter matrix estimator.
{it:Journal of Multivariate Analysis} 71: 161-190.

{phang}
Rousseeuw, P. J., y A. M. Leroy. 1987.
{it:Robust Regression and Outlier Detection}. New York: Wiley.

{phang}
Rousseeuw, P. J., y K. Van Driessen. 1999. A fast algorithm for the minimum
covariance determinant estimator. {it:Technometrics} 41: 212-223.


{marker author}{...}
{title:Autor}

{pstd}
Andres Talavera Cuya{break}
atalaveracuya@gmail.com

{pstd}
Distribuido bajo la licencia GPL v3:
{browse "https://www.gnu.org/licenses/gpl-3.0.txt"}
