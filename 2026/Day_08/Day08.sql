create or alter function fn_AOC_2026_Day_08_GetIndex(@LenSeed int,
														@Index bigint) returns table
as
return with rec as
			(select @Index idx
				union all
				select NewIdx
				from rec
					cross apply (select ceiling((-1 + sqrt(1 + 4*idx*2))/2) Iteration) i1
					cross apply (select (Iteration * (Iteration + 1))/2 + @LenSeed TotalLen
									, (Iteration - 1) * Iteration/2 + @LenSeed PreviousLen
									, (Iteration - 2) * (Iteration - 1)/2 + @LenSeed PreviousLen1) i2
					cross apply (select iif(Idx > PreviousLen, TotalLen - PreviousLen, PreviousLen - PreviousLen1) Added
										, iif(Idx > PreviousLen, Idx - PreviousLen, idx - PreviousLen1) IndexSincePrevious
										, iif(Idx > PreviousLen, Iteration, Iteration - 1) FinalIteration
										) i3
					cross apply(select cast(Added - IndexSincePrevious + FinalIteration as bigint) NewIdx) n
				where Idx > @LenSeed*10
			)
		select min(idx) idx
		from rec
GO
declare @Input varchar(max) =
'Seed: abcde
Password start: 60
Password length: 8'

drop table if exists #Input

select parsename(Input, 3) Seed, cast(parsename(Input, 2) as bigint) Strt, cast(parsename(Input, 1) as bigint) Ln
into #Input
from (select replace(replace(replace(replace(replace(@Input, 'Seed: ', ''), 'Password start: ', '.'), 'Password length: ', '.'), char(13), ''), char(10), '') Input) i

;with rec as
	(select cast(Seed as varchar(max)) st, Strt, Ln, 0 Step
		from #Input
		union all
		select cast(st + reverse(substring(st, NewStep, NewStep)) as varchar(max)) st, Strt, Ln, NewStep
		from rec
			cross apply (select Step + 1 NewStep) n
		where len(st) < Strt + Ln
	)
select top 1 substring(st, Strt, Ln) Answer1
from rec
order by Step desc
option (maxrecursion 32767)

;with rec as
	(select len(Seed) LenSeed, cast(Seed as varchar(max)) st, Strt, Ln, 0 Step
		from #Input
		union all
		select LenSeed, cast(st + reverse(substring(st, NewStep, NewStep)) as varchar(max)) st, Strt, Ln, NewStep
		from rec
			cross apply (select Step + 1 NewStep) n
		where len(st) < LenSeed * 10
	)
	, Final as
	(select top 1 st
		from rec
		order by Step desc
	)
select string_agg(substring(st, idx, 1), '') within group(order by [value]) Answer2
from Final
	cross join #Input
	cross apply generate_series(cast(0 as int), cast(Ln - 1 as int))
	cross apply fn_AOC_2026_Day_08_GetIndex(len(Seed), Strt + [value] + 100000000000000)