FROM alpine:3.20 AS build

RUN apk add --no-cache gcc musl-dev

WORKDIR /app
COPY fight_sim.c .

RUN gcc -O2 -Wall -Wextra -Werror -static -s -o fight_sim fight_sim.c -lm

FROM scratch
ARG VERSION=1.0
LABEL version="${VERSION}"
LABEL description="UFC/Boxing Knockout Probability Simulator"

COPY --from=build /app/fight_sim /fight_sim

USER 65534:65534

ENTRYPOINT ["/fight_sim"]