declare @Program varchar(max) = 'roygbv' 

drop table if exists #Input
drop table if exists #Program

select [value] ordinal, substring(@Program, [value], 1) letter
into #Program
from generate_series(cast(1 as int), cast(len(@Program) as int)) c

select [value] ordinal, substring(Rt, [value], 1) letter
into #Input
from (select 'roygbv' Rt) r
	cross apply generate_series(cast(1 as int), cast(len(Rt) as int)) c

;with i as
	(select i.ordinal i_ordinal
			, lag(i.ordinal, 1, 1) over(order by p.ordinal) last_i_ordinal
		from #Program p
			inner join #Input i on i.letter = p.letter
	)
select sum(iif(i_ordinal > last_i_ordinal
			, i_ordinal - last_i_ordinal
			, 6 - last_i_ordinal + i_ordinal
		)) Answer1
from i

;with i as
	(select i.ordinal i_ordinal
			, lag(i.ordinal, 1, 1) over(order by iif(i.ordinal = 1, 6, i.ordinal) desc) last_i_ordinal
		from #Program p
			inner join #Input i on i.letter = p.letter
	)
select sum(iif(i_ordinal > last_i_ordinal
			, i_ordinal - last_i_ordinal
			, 6 - last_i_ordinal + i_ordinal
		)) Answer2
from i