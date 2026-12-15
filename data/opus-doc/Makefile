

SHELL := bash
include ../../tools/slurMake/slurm.mk


Europarl: OPUS-paragraphs
	${MAKE} -C $</Europarl UNIT=speaker MAX_SIZE=4096 moses
	${MAKE} EUROPARL-move

OpenSubtitles: OPUS-paragraphs
	${MAKE} OPENSUBS-move


OPUS-paragraphs:
	git clone https://github.com/Helsinki-NLP/OPUS-paragraphs.git


EUROPARL_LANGPAIRS := $(notdir $(wildcard OPUS-paragraphs/Europarl/Europarl-speakers-moses/train/*-*))
EUROPARL_LANGPAIRS_DONE := $(patsubst %,Europarl/%.done,${EUROPARL_LANGPAIRS})

.PHONY: EUROPARL-move
EUROPARL-move: ${EUROPARL_LANGPAIRS_DONE}

EUROPARL_PARDIR := OPUS-paragraphs/Europarl/Europarl-speakers-moses/train

${EUROPARL_LANGPAIRS_DONE}:
	@mkdir -p $(dir $@)
	( p=$(notdir $(@:.done=)); \
	  s=$(firstword $(subst -, ,$(notdir $(@:.done=)))); \
	  t=$(lastword $(subst -, ,$(notdir $(@:.done=)))); \
	  S=$(shell iso639 -3 -k $(firstword $(subst -, ,$(notdir $(@:.done=))))); \
	  T=$(shell iso639 -3 -k $(lastword $(subst -, ,$(notdir $(@:.done=))))); \
	  mv ${EUROPARL_PARDIR}/$$p/train.$$s $(dir $@)$$S-$$T.$$S; \
	  mv ${EUROPARL_PARDIR}/$$p/train.$$t $(dir $@)$$S-$$T.$$T; \
	  gzip -f $(dir $@)$$S-$$T.*; )
	@touch $@


## fix the ISO language codes from 2-letters to 3-letters
#
# fix-europarl:
# 	for f in `ls Europarl/*.done`; do \
# 	  s=`echo $$f | cut -f2 -d/ | cut -f1 -d. | cut -f1 -d-`; \
# 	  t=`echo $$f | cut -f2 -d/ | cut -f1 -d. | cut -f2 -d-`; \
# 	  S=`iso639 -3 -n $$s`; \
# 	  T=`iso639 -3 -n $$t`; \
# 	  mv Europarl/$$s-$$t.$$s.gz Europarl/$$S-$$T.$$S.gz; \
# 	  mv Europarl/$$s-$$t.$$t.gz Europarl/$$S-$$T.$$T.gz; \
# 	done


ifneq ($(wildcard OPUS-paragraphs/OpenSubtitles),)
  OPENSUBS_PARDIR := OPUS-paragraphs/OpenSubtitles/OpenSubtitles2024-paragraphs-train-moses/train
  OPENSUBS_LANGPAIRS := $(strip $(shell ${MAKE} -C OPUS-paragraphs/OpenSubtitles -s list-pairs 2>/dev/null | cut -f1 | tr "\n" ' '))
  OPENSUBS_LANGPAIRS_DONE := $(subst :,,$(subst %,,$(patsubst %,OpenSubtitles/%.done,${OPENSUBS_LANGPAIRS})))
endif


.PHONY: OPENSUBS-move
OPENSUBS-move: ${OPENSUBS_LANGPAIRS_DONE}

${OPENSUBS_LANGPAIRS_DONE}: OPUS-paragraphs
	@mkdir -p $(dir $@)
	${MAKE} -C $</OpenSubtitles SET=train LANGPAIRS=$(notdir $(@:.done=)) WORKDIR=$@.d moses
	find $</OpenSubtitles/$@.d -delete
	( p=$(notdir $(@:.done=)); \
	  s=$(firstword $(subst -, ,$(notdir $(@:.done=)))); \
	  t=$(lastword $(subst -, ,$(notdir $(@:.done=)))); \
	  if [ -e ${OPENSUBS_PARDIR}/$$p/train.$$s ] && [ -e ${OPENSUBS_PARDIR}/$$p/train.$$t ]; then \
	    S=$(shell iso639 -3 -k $(firstword $(subst -, ,$(notdir $(@:.done=))))); \
	    T=$(shell iso639 -3 -k $(lastword $(subst -, ,$(notdir $(@:.done=))))); \
	    gzip -c < ${OPENSUBS_PARDIR}/$$p/train.$$s > $(dir $@)$$S-$$T.$$S.gz; \
	    gzip -c < ${OPENSUBS_PARDIR}/$$p/train.$$t > $(dir $@)$$S-$$T.$$T.gz; \
	  fi )
	@touch $@
