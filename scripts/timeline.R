# Draw the timeline on the landing page from data/timeline.csv.
#
# Run it from the website folder whenever you change the CSV:
#   Rscript scripts/timeline.R
# or, in RStudio, open this file and click "Source".
# It writes images/timeline.svg, which index.qmd shows.
#
# The CSV has one row per bar:
#   lane   which row group it goes in (Education, Positions, Teaching, or any new name)
#   label  the text shown above the bar
#   start  YYYY-MM
#   end    YYYY-MM, or empty for "present"
#   show   TRUE or FALSE (FALSE hides a row without deleting it)
#
# Needs: ggplot2 and svglite.

library(ggplot2)

# ---- Settings you may want to change ----------------------------------------------

csv_file  <- "data/timeline.csv"
out_file  <- "images/timeline.svg"
lanes     <- c("Education", "Positions", "Teaching")    # top to bottom; new lanes go last
colors    <- c(Education = "#1A1A1A", Positions = "#0B4F8A", Teaching = "#8A8A8A")
first_year <- 2009
last_year  <- 2027
width_in   <- 10      # figure width in inches
font_size  <- 3       # label size (ggplot units, about 8.5 pt)

# ---- Read and prepare -------------------------------------------------------------

tl <- read.csv(csv_file, stringsAsFactors = FALSE, na.strings = c("", "NA"))
tl <- tl[is.na(tl$show) | tl$show, ]

to_year <- function(x) {
  y <- as.numeric(substr(x, 1, 4))
  m <- as.numeric(substr(x, 6, 7))
  y + (m - 1) / 12
}
today <- as.numeric(format(Sys.Date(), "%Y")) + (as.numeric(format(Sys.Date(), "%m")) - 1) / 12

tl$x0 <- to_year(tl$start)
tl$x1 <- ifelse(is.na(tl$end), today, to_year(tl$end) + 1 / 12)
tl$lane <- factor(tl$lane, levels = unique(c(lanes, tl$lane)))

# Stack bars inside each lane so that neither bars nor labels overlap.
years_per_char <- (last_year + 1 - first_year) / (width_in * 16)
label_w <- nchar(tl$label) * years_per_char
# Labels that would run past the right edge are aligned to the end of their bar instead.
tl$right <- tl$x0 + label_w > last_year + 1
tl$lab_x <- ifelse(tl$right, tl$x1, tl$x0)
tl$lab_from <- ifelse(tl$right, tl$x1 - label_w, tl$x0)
tl$lab_to <- tl$lab_from + label_w
tl <- tl[order(tl$lane, tl$x0), ]
tl$row <- NA_integer_
for (ln in levels(tl$lane)) {
  idx <- which(tl$lane == ln)
  ends <- numeric(0)
  for (i in idx) {
    from <- min(tl$x0[i], tl$lab_from[i])
    reach <- max(tl$x1[i], tl$lab_to[i]) + 0.15
    r <- which(ends <= from)[1]
    if (is.na(r)) { ends <- c(ends, reach); r <- length(ends) } else ends[r] <- reach
    tl$row[i] <- r
  }
}
tl$y <- -tl$row

# ---- Draw --------------------------------------------------------------------------

p <- ggplot(tl) +
  geom_rect(aes(xmin = x0, xmax = x1, ymin = y - 0.18, ymax = y + 0.02, fill = lane)) +
  geom_text(aes(x = lab_x, y = y + 0.3, label = label, hjust = ifelse(right, 1, 0)),
            size = font_size, colour = "#1A1A1A") +
  scale_fill_manual(values = colors, guide = "none") +
  scale_x_continuous(limits = c(first_year, last_year + 1),
                     breaks = seq(first_year, last_year, 2), expand = c(0, 0)) +
  scale_y_continuous(expand = expansion(add = c(0.35, 0.55))) +
  facet_grid(lane ~ ., scales = "free_y", space = "free_y", switch = "y") +
  theme_minimal(base_size = 10) +
  theme(
    axis.title = element_blank(),
    axis.text.y = element_blank(),
    panel.grid.minor = element_blank(),
    panel.grid.major.y = element_blank(),
    panel.grid.major.x = element_line(colour = "#ECECEC", linewidth = 0.3),
    strip.placement = "outside",
    strip.text.y.left = element_text(angle = 0, hjust = 1, colour = "#5E5E5E", size = 9),
    panel.spacing.y = unit(4, "pt"),
    plot.margin = margin(4, 8, 4, 4)
  )

height_in <- 0.4 + 0.42 * sum(tapply(tl$row, tl$lane, max), na.rm = TRUE)
ggsave(out_file, p, width = width_in, height = height_in, device = svglite::svglite)
message("Wrote ", out_file)
