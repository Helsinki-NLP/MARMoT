# Model aliases are positional Make goals, not ordinary workflow targets.
# The first goal selects the model for the remaining goals in this invocation.

# The literal first command-line goal is not necessarily a model alias.
COMMAND_FIRST_GOAL := $(firstword $(MAKECMDGOALS))
FIRST_GOAL := $(COMMAND_FIRST_GOAL)
ifneq ($(filter $(COMMAND_FIRST_GOAL),$(MODEL_ALIASES)),)
  MODELDIR := $(MODEL_$(COMMAND_FIRST_GOAL))
  MODEL_ALIAS_USED := 1
else
  MODEL_ALIAS_USED := 0
  # Recover the registered alias for explicit MODELDIR invocations.
  ifneq ($(strip $(MODELDIR)),)
    MATCHING_MODEL_ALIASES := $(strip \
      $(foreach a,$(MODEL_ALIASES),\
        $(if $(filter $(patsubst %/,%,$(MODELDIR)),\
                     $(patsubst %/,%,$(MODEL_$(a)))),$(a))))

    ifeq ($(words $(MATCHING_MODEL_ALIASES)),1)
      FIRST_GOAL := $(MATCHING_MODEL_ALIASES)
    endif
  endif
endif
# If any alias appears later in the goal list, reject it.
LATE_MODEL_GOALS := $(filter $(MODEL_ALIASES),$(wordlist 2,$(words $(MAKECMDGOALS)),$(MAKECMDGOALS)))
ifneq ($(strip $(LATE_MODEL_GOALS)),)
  $(error Put the model alias first, e.g. 'make $(firstword $(LATE_MODEL_GOALS)) mk-yamls')
endif
# If more than one alias appears anywhere, reject it.
ALL_MODEL_GOALS := $(filter $(MODEL_ALIASES),$(MAKECMDGOALS))
ifneq ($(words $(ALL_MODEL_GOALS)),0)
  ifneq ($(words $(ALL_MODEL_GOALS)),1)
    $(error Please specify exactly one model alias. Run 'make list' to see choices.)
  endif
endif

# Prevent workflow targets from running without a model, but allow help/list.
NON_MODEL_GOALS := $(filter-out $(STATIC_GOALS) $(MODEL_ALIASES),$(MAKECMDGOALS))
ifneq ($(strip $(NON_MODEL_GOALS)),)
  ifndef MODELDIR
    $(error MODELDIR is unset. Use 'make list' or 'make <alias> <target>' or 'make MODELDIR=/path/to/model <target>')
  endif
endif
